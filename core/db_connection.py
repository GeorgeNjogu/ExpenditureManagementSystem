import os
import pymysql
from dotenv import load_dotenv

# Load environment variables from the .env file
load_dotenv()


class DBConnection:
    def __init__(self):
        self.host = os.getenv("DB_HOST")
        self.user = os.getenv("DB_USER")
        self.password = os.getenv("DB_PASSWORD")
        self.database = os.getenv("DB_NAME")
        self.port = int(os.getenv("DB_PORT", 3303))

    def get_connection(self):
        """Establishes and returns a connection to the MySQL database."""
        try:
            connection = pymysql.connect(
                host=self.host,
                user=self.user,
                password=self.password,
                database=self.database,
                port=self.port,
                cursorclass=pymysql.cursors.DictCursor
            )
            return connection
        except pymysql.MySQLError as e:
            print(f"Error while connecting to MySQL: {e}")
            return None

    def close_connection(self, connection):
        """Safely closes the database connection."""
        if connection and connection.open:
            connection.close()
