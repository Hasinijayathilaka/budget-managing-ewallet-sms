from flask import Flask, request, jsonify
from flask_cors import CORS
import re
from datetime import datetime
import dateutil.parser

app = Flask(__name__)
CORS(app)

# --- Utility Mapping ---
utility_map = {
    "Electricity": ["electricity", "power bill", "electricity bill"],
    "Water": ["water", "water bill"],
    "Gas": ["gas", "gas bill"],
    "Internet": ["internet", "broadband", "wifi", "data"]
}

# --- Helper Functions ---

def try_parse_date(sms, fallback):
    patterns = [
        r'(?:paid|debited|credited|received|withdrawn|deposited|on)\s+(\d{1,2}[/-][A-Za-z]{3}[/-]?\d{4})',
        r'(?:paid|debited|credited|received|withdrawn|deposited|on)\s+(\d{1,2}[/-]\d{1,2}[/-]\d{2,4})',
        r'(?:paid|debited|credited|received|withdrawn|deposited|on)\s+(\d{1,2}\s+[A-Za-z]{3,9}\s+\d{4})',
        r'(\d{1,2}[/-][A-Za-z]{3}[/-]?\d{4})',
        r'(\d{1,2}[/-]\d{1,2}[/-]\d{2,4})',
        r'(\d{1,2}\s+[A-Za-z]{3,9}\s+\d{4})'
    ]
    for pat in patterns:
        m = re.search(pat, sms, re.IGNORECASE)
        if m:
            try:
                return dateutil.parser.parse(m.group(1), dayfirst=True)
            except:
                pass
    try:
        return dateutil.parser.parse(sms, fuzzy=True, dayfirst=True)
    except:
        return fallback

def extract_due_date(sms):
    patterns = [
        r'\b(?:due(?: on| by)?|pay(?: by)?)\s*[:\-–]?\s*(\d{1,2}[/-][A-Za-z]{3}[/-]?\d{4})',
        r'\b(?:due(?: on| by)?|pay(?: by)?)\s*[:\-–]?\s*(\d{1,2}[/-]\d{1,2}[/-]\d{2,4})',
        r'\bon\s+(\d{1,2}\s+[A-Za-z]{3,9}\s+\d{4})'
    ]
    for pat in patterns:
        m = re.search(pat, sms, re.IGNORECASE)
        if m:
            try:
                return dateutil.parser.parse(m.group(1), dayfirst=True).date().isoformat()
            except:
                continue
    return None

def extract_balance(sms):
    pattern = r'(?:avail(?:able)?\s*bal(?:ance)?|availbal|avl\s*bal|balance\s*available|available\s*balance|bal)\s*[:\-]?\s*(?:Rs\.?|INR|LKR)?\s*([\d,]+(?:\.\d{1,2})?)'
    m = re.search(pattern, sms, re.IGNORECASE)
    if m:
        try:
            return float(m.group(1).replace(",", ""))
        except:
            return None
    return None

def extract_account_or_card(sms):
    patterns = [
        r'(?:A/C|ACC(?:OUNT)?)[^\dA-Z]{0,6}X{0,10}(\d{3,5})',
        r'card ending\s*[*Xx\s]*(\d{3,5})',
        r'account ending\s*[*Xx\s]*(\d{3,5})',
        r'cc ending\s*[*Xx\s]*(\d{3,5})',
        r'\bXXXXXXXXXX?(\d{3,5})\b'
    ]
    for pat in patterns:
        m = re.search(pat, sms, re.IGNORECASE)
        if m:
            return 'XXXXXXXXXX' + m.group(1)
    return None

def extract_amount(sms):
    pattern = r'(?:Rs\.?|INR|LKR)?\s*([\d,]+(?:\.\d{1,2})?)'
    matches = list(re.finditer(pattern, sms, re.IGNORECASE))
    if not matches:
        return None

    amounts = []
    for m in matches:
        amount_str = m.group(1)
        try:
            amt = float(amount_str.replace(",", ""))
        except:
            continue
        context = sms[max(0, m.start() - 30):m.end() + 30].lower()
        amounts.append((amt, context))

    keywords = ['debited', 'credited', 'paid', 'withdrawn', 'purchase', 'payment', 'received', 'deposit', 'bill', 'due', 'txn', 'txn auth']
    for amt, ctx in amounts:
        if any(kw in ctx for kw in keywords):
            return amt

    for amt, ctx in amounts:
        if not any(bkw in ctx for bkw in ['bal', 'avail']):
            return amt

    return amounts[0][0] if amounts else None

def detect_utility(sms_lower):
    utilities = []
    for label, kws in utility_map.items():
        for kw in kws:
            for m in re.finditer(rf'\b{re.escape(kw)}\b', sms_lower):
                utilities.append((m.start(), label))
    if utilities:
        utilities.sort(key=lambda x: x[0])
        return utilities[0][1]
    return None

# --- Main Parser Function ---
def parse_sms(text, sender_id=None, recv_at=None):
    fallback = datetime.fromisoformat(recv_at) if recv_at else datetime.now()
    clean = re.sub(r'\s+', ' ', text.lower())

    now = datetime.now().isoformat()

    parsed = {
        "original_text": text,
        "parsed_at": now,
        "txn_date": now,
        "is_bank_sms": False,
        "is_reminder": False,
        "type": "",
        "amount": extract_amount(text),
        "balance": extract_balance(text),
        "account_or_card": extract_account_or_card(text),
        "utility": detect_utility(clean),
        "due_date": extract_due_date(text),
        "is_active_reminder": False,
        "entities": []
    }

    # Keyword Detection
    payment_keywords = r'\b(paid|debit(?:ed)?|withdrawn|purchase|pos|atm|payment|trx|transaction|txn|txn auth)\b'
    income_keywords = r'\b(received|credit(?:ed)?|deposit|inflow|no book deposit)\b'
    
    has_payment_kw = re.search(payment_keywords, clean)
    has_income_kw = re.search(income_keywords, clean)

    txn_dt = try_parse_date(text, fallback)
    parsed["txn_date"] = txn_dt.isoformat() if txn_dt else None

    is_transaction = has_payment_kw or has_income_kw
    is_reminder_candidate = parsed["due_date"] and parsed["amount"] and parsed["utility"] and not is_transaction

    if is_reminder_candidate:
        parsed["is_reminder"] = True
        parsed["is_active_reminder"] = True
        parsed["type"] = "reminder"
    elif is_transaction:
        parsed["is_bank_sms"] = True
        parsed["type"] = "expense" if has_payment_kw else "income"
    elif parsed["account_or_card"] or parsed["balance"] is not None:
        parsed["is_bank_sms"] = True

    return parsed

# --- Bulk Parser Endpoint ---
@app.route('/parse_sms_bulk', methods=['POST'])
def parse_bulk():
    sms_list = request.get_json().get("sms_list", [])
    parsed_list = []

    for sms in sms_list:
        p = parse_sms(sms["text"], sms.get("sender_id"), sms.get("received_at"))
        if p:
            parsed_list.append(p)

    # Get latest balance based on txn_date
    latest = None
    for p in parsed_list:
        if p["balance"] is not None and (latest is None or p["txn_date"] > latest["txn_date"]):
            latest = p

    latest_balance = latest["balance"] if latest else None

    return jsonify({
        "latest_balance": latest_balance,
        "parsed_sms": parsed_list
    })

# --- Run the Flask App ---
if __name__ == "__main__":
    app.run(debug=True)
