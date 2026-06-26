from core.db_connection import DBConnection
from werkzeug.security import generate_password_hash, check_password_hash


class AuthManager:
    def __init__(self):
        self.db = DBConnection()

    def register_user(self, name, email, password, role):
        # ... (Keep your existing register_user code exactly as it is) ...
        conn = self.db.get_connection()
        if not conn:
            return {"status": "error", "message": "Database connection failed"}

        try:
            cursor = conn.cursor()
            cursor.execute("SELECT * FROM Users WHERE email = %s", (email,))
            if cursor.fetchone():
                return {"status": "error", "message": "Email is already registered."}

            hashed_pw = generate_password_hash(password)
            query = "INSERT INTO Users (name, email, password_hash, role) VALUES (%s, %s, %s, %s)"
            cursor.execute(query, (name, email, hashed_pw, role))
            conn.commit()
            return {"status": "success", "message": f"{role} registered successfully!"}
        except Exception as e:
            return {"status": "error", "message": str(e)}
        finally:
            self.db.close_connection(conn)

    def login_user(self, email, password):
        """Verifies credentials and returns user data if successful."""
        conn = self.db.get_connection()
        if not conn:
            return {"status": "error", "message": "Database connection failed"}

        try:
            cursor = conn.cursor()

            # 1. Find the user by their email
            cursor.execute("SELECT * FROM Users WHERE email = %s", (email,))
            user = cursor.fetchone()

            # 2. Check if user exists AND the password matches the hash
            if user and check_password_hash(user['password_hash'], password):

                # 3. Package the user data to send to the frontend (NEVER send the password_hash back!)
                user_data = {
                    "user_id": user['user_id'],
                    "name": user['name'],
                    "email": user['email'],
                    "role": user['role']
                }
                return {"status": "success", "message": "Login successful", "user": user_data}
            else:
                return {"status": "error", "message": "Invalid email or password."}

        except Exception as e:
            return {"status": "error", "message": str(e)}
        finally:
            self.db.close_connection(conn)
