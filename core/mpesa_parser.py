import re
from datetime import datetime


class MPesaParser:
    def parse_sms(self, sms_text):
        """Extracts amount, merchant, and date from a standard M-Pesa 'Buy Goods' SMS."""
        try:
            # 1. Regex patterns to hunt down the specific data we need
            amount_match = re.search(r"Ksh\s*([\d,]+\.\d{2})", sms_text)
            merchant_match = re.search(r"paid to\s+(.*?)\s+on", sms_text)

            # Looks for a date format like DD/MM/YY
            date_match = re.search(r"on\s+(\d{1,2}/\d{1,2}/\d{2})", sms_text)

            if amount_match and merchant_match and date_match:
                # 2. Clean the data (remove commas from amounts so Python can do math on them)
                amount = float(amount_match.group(1).replace(',', ''))
                merchant = merchant_match.group(1).strip()

                # 3. Format the date for MySQL (Convert from DD/MM/YY to YYYY-MM-DD)
                raw_date = date_match.group(1)
                formatted_date = datetime.strptime(
                    raw_date, "%d/%m/%y").strftime("%Y-%m-%d")

                return {
                    "status": "success",
                    "data": {
                        "amount": amount,
                        "description": merchant,
                        "expense_date": formatted_date
                    }
                }
            else:
                return {"status": "error", "message": "Could not recognize M-Pesa SMS format."}

        except Exception as e:
            return {"status": "error", "message": f"Parsing error: {str(e)}"}
