from flask import Flask, jsonify, request
from core.db_connection import DBConnection
from core.auth import AuthManager
from core.transactions import TransactionManager
from core.budgets import BudgetManager
from core.mpesa_parser import MPesaParser
import pymysql.cursors
from datetime import datetime

app = Flask(__name__)
auth_manager = AuthManager()  # Initialize our new classes
transaction_manager = TransactionManager()
budget_manager = BudgetManager()
mpesa_parser = MPesaParser()


@app.route('/', methods=['GET'])
def health_check():
    """A simple route to check if the API and Database are running."""
    db = DBConnection()
    conn = db.get_connection()

    if conn and conn.open:
        db.close_connection(conn)
        return jsonify({
            "status": "success",
            "message": "EMS API is running and connected to MySQL!"
        }), 200
    else:
        return jsonify({
            "status": "error",
            "message": "EMS API is running, but Database connection failed."
        }), 500


@app.route('/api/register', methods=['POST'])
def register():
    """Endpoint for creating a new user."""
    data = request.get_json()  # Get the JSON data sent by the user

    # 1. Validate that all required fields were provided
    if not data or not all(k in data for k in ("name", "email", "password", "role")):
        return jsonify({"status": "error", "message": "Missing required fields"}), 400

    # 2. Validate the role matches our database ENUM
    valid_roles = ['Student', 'SME Owner', 'Admin']
    if data['role'] not in valid_roles:
        return jsonify({"status": "error", "message": f"Invalid role. Must be one of: {valid_roles}"}), 400

    # 3. Pass the data to our AuthManager
    result = auth_manager.register_user(
        data['name'],
        data['email'],
        data['password'],
        data['role']
    )

    # 4. Return the appropriate HTTP status code
    status_code = 201 if result['status'] == 'success' else 400
    return jsonify(result), status_code


@app.route('/api/login', methods=['POST'])
def login():
    """Endpoint for user login."""
    data = request.get_json()

    # 1. Ensure the frontend sent both email and password
    if not data or not all(k in data for k in ("email", "password")):
        return jsonify({"status": "error", "message": "Missing email or password"}), 400

    # 2. Pass the credentials to the AuthManager
    result = auth_manager.login_user(data['email'], data['password'])

    # 3. Return 200 OK for success, or 401 Unauthorized for bad credentials
    status_code = 200 if result['status'] == 'success' else 401
    return jsonify(result), status_code


@app.route('/api/transactions', methods=['POST'])
def add_expense():
    """Endpoint for adding a manual cash expense."""
    data = request.get_json()

    # 1. Validate required fields (description is optional)
    required_fields = ("user_id", "category_id", "amount", "expense_date")
    if not data or not all(k in data for k in required_fields):
        return jsonify({"status": "error", "message": "Missing required fields"}), 400

    # 2. Pass the data to the TransactionManager
    result = transaction_manager.add_manual_expense(
        user_id=data['user_id'],
        category_id=data['category_id'],
        amount=data['amount'],
        # Use .get() so it doesn't crash if missing
        description=data.get('description', ''),
        expense_date=data['expense_date']
    )

    # 3. Return the response
    status_code = 201 if result['status'] == 'success' else 400
    return jsonify(result), status_code


@app.route('/api/budgets', methods=['POST'])
def set_budget():
    """Endpoint for setting or updating a monthly budget."""
    data = request.get_json()

    required_fields = ("user_id", "category_id", "limit_amount", "month_year")
    if not data or not all(k in data for k in required_fields):
        return jsonify({"status": "error", "message": "Missing required fields"}), 400

    # The month_year should be formatted as 'YYYY-MM-01' (always the 1st of the month)
    result = budget_manager.set_budget(
        user_id=data['user_id'],
        category_id=data['category_id'],
        limit_amount=data['limit_amount'],
        month_year=data['month_year']
    )

    status_code = 200 if result['status'] == 'success' else 400
    return jsonify(result), status_code


@app.route('/api/parse-sms', methods=['POST'])
def parse_mpesa_sms():
    """Parses an M-Pesa SMS, auto-categorizes it, and saves it to the database."""
    data = request.get_json()

    # Now we require the user_id so we know whose account to save the expense to
    if not data or "sms_text" not in data or "user_id" not in data:
        return jsonify({"status": "error", "message": "Missing sms_text or user_id"}), 400

    # 1. Parse the raw text
    parsed_result = mpesa_parser.parse_sms(data['sms_text'])

    if parsed_result['status'] == 'error':
        return jsonify(parsed_result), 400

    expense_data = parsed_result['data']
    merchant_name = expense_data['description'].lower()

    # 2. Algorithmic Auto-Categorization (Keyword Matching)
    category_id = 5  # Default to ID 5: 'Miscellaneous'

    if "naivas" in merchant_name or "carrefour" in merchant_name or "quickmart" in merchant_name:
        category_id = 1  # ID 1: Food & Groceries
    elif "kplc" in merchant_name or "water" in merchant_name:
        category_id = 2  # ID 2: Rent & Utilities
    elif "uber" in merchant_name or "bolt" in merchant_name or "shell" in merchant_name:
        category_id = 3  # ID 3: Transport

    # 3. Save directly to the database
    save_result = transaction_manager.add_parsed_expense(
        user_id=data['user_id'],
        category_id=category_id,
        amount=expense_data['amount'],
        description=f"M-Pesa: {expense_data['description']}",
        expense_date=expense_data['expense_date']
    )

    # 4. Return a detailed receipt to the frontend
    final_response = {
        "status": save_result['status'],
        "message": save_result['message'],
        "extracted_data": expense_data,
        "assigned_category_id": category_id
    }

    status_code = 201 if save_result['status'] == 'success' else 500
    return jsonify(final_response), status_code


@app.route('/api/transactions', methods=['GET'])
def get_transactions():
    """Endpoint to fetch transactions for a specific logged-in user."""
    # 1. Safely grab the user_id from the Flutter request
    user_id = request.args.get('user_id')

    if not user_id:
        return jsonify({"status": "error", "message": "Missing user_id parameter"}), 400

    db = DBConnection()
    conn = db.get_connection()
    if not conn:
        return jsonify({"status": "error", "message": "Database connection failed"}), 500

    try:
        cursor = conn.cursor(pymysql.cursors.DictCursor)
        # 2. Dynamically fetch only THIS user's data
        query = """
            SELECT description as merchant, amount, category_id, expense_date as date 
            FROM Expenses 
            WHERE user_id = %s 
            ORDER BY expense_date DESC 
            LIMIT 10
        """
        cursor.execute(query, (user_id,))
        transactions = cursor.fetchall()

        return jsonify({"status": "success", "data": transactions}), 200
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 500
    finally:
        db.close_connection(conn)


@app.route('/api/budget-summary', methods=['GET'])
def get_budget_summary():
    """Calculates total spending per category for the current month."""
    user_id = request.args.get('user_id')
    if not user_id:
        return jsonify({"status": "error", "message": "Missing user_id parameter"}), 400

    db = DBConnection()
    conn = db.get_connection()
    if not conn:
        return jsonify({"status": "error", "message": "Database connection failed"}), 500

    try:
        cursor = conn.cursor(pymysql.cursors.DictCursor)
        current_month = datetime.now().strftime('%Y-%m')  # Gets 'YYYY-MM'

        # Safely adds up all amounts for this user, this month, grouped by category
        query = """
            SELECT category_id, SUM(amount) as total_spent 
            FROM Expenses 
            WHERE user_id = %s AND expense_date LIKE %s
            GROUP BY category_id
        """
        cursor.execute(query, (user_id, current_month + '%'))
        raw_data = cursor.fetchall()

        # Convert Decimals to Floats so Flask doesn't crash during JSON conversion
        clean_data = {}
        for row in raw_data:
            clean_data[str(row['category_id'])] = float(row['total_spent'])

        return jsonify({"status": "success", "data": clean_data}), 200
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 500
    finally:
        db.close_connection(conn)


if __name__ == '__main__':
    # Run the app in debug mode for development
    app.run(debug=True, port=5000)
