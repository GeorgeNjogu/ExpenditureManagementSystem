from core.db_connection import DBConnection


class TransactionManager:
    def __init__(self):
        self.db = DBConnection()

    def add_manual_expense(self, user_id, category_id, amount, description, expense_date):
        """Inserts a new manual cash entry into the Expenses table."""
        conn = self.db.get_connection()
        if not conn:
            return {"status": "error", "message": "Database connection failed"}

        try:
            cursor = conn.cursor()

            # Insert the expense, defaulting the status to 'Manual'
            query = """
                INSERT INTO Expenses (user_id, category_id, amount, description, expense_date, status) 
                VALUES (%s, %s, %s, %s, %s, 'Manual')
            """
            cursor.execute(query, (user_id, category_id,
                           amount, description, expense_date))
            conn.commit()  # Save the new row

            return {"status": "success", "message": "Expense added successfully!"}

        except Exception as e:
            return {"status": "error", "message": str(e)}
        finally:
            self.db.close_connection(conn)

    def add_parsed_expense(self, user_id, category_id, amount, description, expense_date):
        """Inserts an automated M-Pesa expense into the database."""
        conn = self.db.get_connection()
        if not conn:
            return {"status": "error", "message": "Database connection failed"}

        try:
            cursor = conn.cursor()

            # Insert the expense, defaulting the status to 'Parsed'
            query = """
                INSERT INTO Expenses (user_id, category_id, amount, description, expense_date, status) 
                VALUES (%s, %s, %s, %s, %s, 'Parsed')
            """
            cursor.execute(query, (user_id, category_id,
                           amount, description, expense_date))
            conn.commit()

            return {"status": "success", "message": "Parsed M-Pesa expense automatically saved!"}

        except Exception as e:
            return {"status": "error", "message": str(e)}
        finally:
            self.db.close_connection(conn)
