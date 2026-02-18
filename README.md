Pesapal Payment Demo App
A production-grade mobile payment demonstration showcasing a full-stack integration between Flutter and FastAPI. It simulates a real-world fintech architecture with Pesapal (Sandbox), Card Tokenization, and Bank Transfers.

 📺 Watch the 90-Second Demo Video Here 

Features Implemented
Authentication: Secure JWT (Access + Refresh token rotation) with bcrypt hashing.

Payment Gateways:

Pesapal V3: End-to-end flow with In-App WebView and IPN Callback handling.

Card Payments: Client-side tokenization (simulated) to ensure PCI compliance.

Mock Bank: Simulated async bank transfer with latency handling.

Offline-First Architecture: Caches the last 20 transactions using FlutterSecureStorage for offline viewing.

Receipts: On-device PDF generation and sharing.

Security: HTTPS enforcement, environment variable management, and secure storage.

Tech Stack
Backend API
Framework: FastAPI (Python 3.13) + Uvicorn

Database: PostgreSQL (Production) / SQLite (Demo default)

ORM: SQLAlchemy + Alembic (Migrations)

Testing: Pytest + Httpx

Mobile Frontend
Framework: Flutter (Dart)

Architecture: MVVM with Clean Architecture principles.

State Management: Riverpod

Networking: Dio (with Interceptors for auto-token refresh).

🚀 Getting Started
1. Backend Setup
Prerequisites: Python 3.13+, Virtualenv.

Bash
cd backend
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate
pip install -r requirements.txt
Configuration (.env):
Create a .env file in the backend/ root:

Ini, TOML
DATABASE_URL=sqlite:///./sql_app.db
JWT_SECRET=your_super_secret_key_change_this
PESAPAL_CONSUMER_KEY=your_sandbox_key
PESAPAL_CONSUMER_SECRET=your_sandbox_secret
Initialize Database:

Bash
# Run migrations to create tables
alembic upgrade head
Run Server:

Bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
Note: Running with --host 0.0.0.0 allows the Android Emulator to access the API via 10.0.2.2.

2. Mobile App Setup
Prerequisites: Flutter SDK, Android Emulator / iOS Simulator.

API Configuration:
If running on Android Emulator, ensure lib/core/constants.dart (or your config file) points to:
static const String baseUrl = "http://10.0.2.2:8000";

Run App:

Bash
cd flutter_app
flutter pub get
flutter run
🧪 Testing
Backend Tests
Includes unit tests for Auth and mock Payment flows.

Bash
cd backend
pytest
🔑 Demo Credentials
Pre-seeded user (optional):

Email: demo@pesapal.com

Password: TestPass123!

License
MIT