from core.db_connection import DBConnection


class BudgetManager:
    def __init__(self):
        self.db = DBConnection()

    def set_budget(self, user_id, category_id, limit_amount, month_year):
        """Sets or updates a monthly budget limit for a specific category."""
        conn = self.db.get_connection()
        if not conn:
            return {"status": "error", "message": "Database connection failed"}

        try:
            cursor = conn.cursor()

            # 1. Check if a budget already exists for this user, category, and month
            query_check = """
                SELECT budget_id FROM Budgets 
                WHERE user_id = %s AND category_id = %s AND month_year = %s
            """
            cursor.execute(query_check, (user_id, category_id, month_year))
            existing_budget = cursor.fetchone()

            if existing_budget:
                # 2. If it exists, update the limit
                query_update = """
                    UPDATE Budgets SET limit_amount = %s 
                    WHERE budget_id = %s
                """
                cursor.execute(query_update, (limit_amount,
                               existing_budget['budget_id']))
                message = "Budget updated successfully!"
            else:
                # 3. If it doesn't exist, insert a new row
                query_insert = """
                    INSERT INTO Budgets (user_id, category_id, limit_amount, month_year) 
                    VALUES (%s, %s, %s, %s)
                """
                cursor.execute(
                    query_insert, (user_id, category_id, limit_amount, month_year))
                message = "New budget set successfully!"

            conn.commit()
            return {"status": "success", "message": message}

        except Exception as e:
            return {"status": "error", "message": str(e)}
        finally:
            self.db.close_connection(conn)
