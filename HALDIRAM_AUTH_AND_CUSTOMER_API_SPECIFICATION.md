# Haldiram's Customer Authentication & Profile API Specification

> **Target Audience**: Backend Engineering Team (FastAPI / Python)  
> **Service**: Haldiram's Native Consumer Mobile App (Android / iOS / Web)  
> **Base URL**: `http://localhost:8000/api/v1/haldiram` (or `https://api.pos.haldirams.com/api/v1/haldiram`)  
> **Format**: JSON (`Content-Type: application/json`, `Accept: application/json`)

---

## 1. Architecture Overview

Food delivery applications (like Swiggy, Zomato, and Haldiram's) follow a **passwordless Mobile Number + OTP** authentication flow. Users should never be forced to remember passwords.

```mermaid
sequenceDiagram
    autonumber
    actor Customer as Flutter Mobile App
    participant Backend as FastAPI Backend
    participant SMS as SMS Gateway (MSG91 / Twilio)
    participant Redis as Redis / DB (OTP & Rate Limiting)
    participant DB as Haldiram Customer DB / POS

    Customer->>Backend: POST /auth/send-otp (phone: "+91-9876543210")
    Backend->>Redis: Check Rate Limit (max 3 per 5 mins)
    Backend->>Redis: Store OTP Hash (TTL 300s)
    Backend->>SMS: Dispatch DLT SMS with 4 or 6-digit OTP
    SMS-->>Customer: User receives SMS
    Customer->>Backend: POST /auth/verify-otp (phone, otp)
    Backend->>Redis: Verify OTP Hash & Expiry
    alt Invalid OTP
        Backend-->>Customer: 400 Bad Request / 401 Unauthorized
    else Valid OTP
        Backend->>DB: Get or Create Customer Record
        Backend-->>Customer: 200 OK + JWT Bearer Token + Customer Profile
    end
```

---

## 2. API Endpoints Specification

---

### 2.1 Send OTP
Initiates login or registration by sending an OTP to the user's mobile number.

- **Method & Route**: `POST /api/v1/haldiram/auth/send-otp`
- **Authentication**: None (Public)
- **Rate Limit**: Maximum 3 requests per 5 minutes per phone number / IP.

#### Request Headers
```http
POST /api/v1/haldiram/auth/send-otp HTTP/1.1
Host: 192.168.1.130:8000
Content-Type: application/json
Accept: application/json
```

#### Request Body
```json
{
  "phone": "+91-9876543210"
}
```

| Field | Type | Required | Description |
|---|---|---|---|
| `phone` | `string` | **Yes** | 10-digit Indian mobile number with optional `+91-` or `+91` prefix. E.g., `+91-9876543210` or `9876543210`. |

#### Success Response (`200 OK`)
```json
{
  "status": "success",
  "message": "OTP sent successfully via SMS",
  "phone": "+91-9876543210",
  "resend_available_in_seconds": 30,
  "expires_in_seconds": 300
}
```

#### Error Responses
- **`400 Bad Request`**: Invalid phone number format
  ```json
  {
    "detail": "Invalid mobile number. Please enter a valid 10-digit Indian phone number."
  }
  ```
- **`429 Too Many Requests`**: Rate limit exceeded
  ```json
  {
    "detail": "Too many OTP requests. Please wait 2 minutes before requesting again."
  }
  ```

---

### 2.2 Verify OTP & Login
Validates the entered OTP. If the user doesn't exist, automatically registers a new Haldiram Club member profile.

- **Method & Route**: `POST /api/v1/haldiram/auth/verify-otp`
- **Authentication**: None (Public)

#### Request Body
```json
{
  "phone": "+91-9876543210",
  "otp": "1234",
  "device_id": "android-fcm-token-xyz"
}
```

| Field | Type | Required | Description |
|---|---|---|---|
| `phone` | `string` | **Yes** | Mobile number to verify. |
| `otp` | `string` | **Yes** | 4-digit or 6-digit OTP code received by user. |
| `device_id` | `string` | No | Optional FCM Token or Unique Device Identifier for push notifications. |

#### Success Response (`200 OK`)
```json
{
  "status": "success",
  "token_type": "Bearer",
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "expires_in_seconds": 2592000,
  "is_new_user": false,
  "customer": {
    "customer_id": "CUST-77491",
    "name": "Kirtiman Sharma",
    "phone": "+91-9876543210",
    "email": "kirtiman@haldiram.com",
    "tier": "PLATINUM",
    "available_points": 840,
    "points_value_inr": 210.0,
    "default_delivery_address": "Flat 402, Royal Palms, Connaught Place, New Delhi",
    "city": "Delhi NCR"
  }
}
```

#### Error Responses
- **`400 Bad Request`**: Incorrect OTP
  ```json
  {
    "detail": "Invalid OTP code. Please check your SMS and try again."
  }
  ```
- **`410 Gone`**: Expired OTP
  ```json
  {
    "detail": "OTP has expired. Please request a new OTP."
  }
  ```

---

### 2.3 Get Current Authenticated Profile (`/me`)
Fetches the profile and live loyalty balance of the currently logged-in customer using their Bearer JWT.

- **Method & Route**: `GET /api/v1/haldiram/auth/me`
- **Authentication**: `Bearer <access_token>`

#### Request Headers
```http
GET /api/v1/haldiram/auth/me HTTP/1.1
Host: 192.168.1.130:8000
Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
Accept: application/json
```

#### Success Response (`200 OK`)
```json
{
  "customer_id": "CUST-77491",
  "name": "Kirtiman Sharma",
  "phone": "+91-9876543210",
  "email": "kirtiman@haldiram.com",
  "tier": "PLATINUM",
  "available_points": 840,
  "points_value_inr": 210.0,
  "default_delivery_address": "Flat 402, Royal Palms, Connaught Place, New Delhi",
  "city": "Delhi NCR",
  "saved_addresses": [
    {
      "id": "ADDR-1",
      "label": "Home",
      "address": "Flat 402, Royal Palms, Connaught Place, New Delhi",
      "is_default": true
    },
    {
      "id": "ADDR-2",
      "label": "Office",
      "address": "Tower B, Cyber City, Gurugram, Haryana",
      "is_default": false
    }
  ]
}
```

#### Error Response
- **`401 Unauthorized`**: Token missing or expired
  ```json
  {
    "detail": "Could not validate credentials or session expired."
  }
  ```

---

### 2.4 Update Profile & Delivery Address
Allows the user to update their name, email, dietary preferences, and saved delivery address.

- **Method & Route**: `PUT /api/v1/haldiram/auth/profile`
- **Authentication**: `Bearer <access_token>`

#### Request Body
```json
{
  "name": "Kirtiman Sharma",
  "email": "kirtiman.sharma@example.com",
  "default_delivery_address": "Flat 402, Royal Palms, Connaught Place, New Delhi",
  "city": "Delhi NCR"
}
```

#### Success Response (`200 OK`)
```json
{
  "status": "success",
  "message": "Profile updated successfully",
  "customer": {
    "customer_id": "CUST-77491",
    "name": "Kirtiman Sharma",
    "phone": "+91-9876543210",
    "email": "kirtiman.sharma@example.com",
    "default_delivery_address": "Flat 402, Royal Palms, Connaught Place, New Delhi",
    "city": "Delhi NCR"
  }
}
```

---

### 2.5 Logout
Invalidates the current session token.

- **Method & Route**: `POST /api/v1/haldiram/auth/logout`
- **Authentication**: `Bearer <access_token>`

#### Success Response (`200 OK`)
```json
{
  "status": "success",
  "message": "Logged out successfully"
}
```

---

## 3. Order & Loyalty Linking with JWT Token

Currently, `POST /api/v1/haldiram/orders` takes customer details manually in JSON. When Auth is enabled:

1. **Client Header**: The mobile app will send:
   ```http
   Authorization: Bearer <jwt_access_token>
   ```
2. **Backend Automatic Injection**:
   In FastAPI, use `Depends(get_current_customer)`:
   ```python
   @router.post("/orders")
   async def create_order(
       payload: OrderCreateRequest,
       current_user: Customer = Depends(get_current_customer)
   ):
       # Automatically attach customer_id and loyalty wallet to this sales order!
       sales_order.customer_id = current_user.customer_id
       ...
   ```
3. **Guest Checkout Fallback**:
   If `Authorization` header is omitted, the backend should allow guest ordering by reading the `customer` object inside the JSON body.

---

## 4. Test Numbers & Bypass for Development / Testing

To enable seamless Flutter development, automated unit tests, and Play Store / App Store QA review without spending SMS gateway credits:

> [!IMPORTANT]
> **Static OTP for Testing**:  
> For phone numbers:
> - `+91-9876543210`
> - `+91-9899123456`
> - Any number ending with `0000` (e.g. `+91-9999900000`)  
> 
> The backend should **NOT send a real SMS** and should **accept `1234`** as the valid OTP.

---

## 5. Python FastAPI Implementation Template (For Backend Developer)

```python
from fastapi import APIRouter, HTTPException, Depends, status
from pydantic import BaseModel, Field
from typing import Optional
import datetime
import jwt

router = APIRouter(prefix="/api/v1/haldiram/auth", tags=["Haldiram Authentication"])

SECRET_KEY = "haldiram_jwt_super_secret_key"
ALGORITHM = "HS256"

class SendOtpRequest(BaseModel):
    phone: str = Field(..., example="+91-9876543210")

class VerifyOtpRequest(BaseModel):
    phone: str = Field(..., example="+91-9876543210")
    otp: str = Field(..., example="1234")
    device_id: Optional[str] = None

class ProfileUpdateRequest(BaseModel):
    name: Optional[str] = None
    email: Optional[str] = None
    default_delivery_address: Optional[str] = None
    city: Optional[str] = None

@router.post("/send-otp")
async def send_otp(req: SendOtpRequest):
    # 1. Validate Indian phone number (10 digits)
    clean_phone = "".join(filter(str.isdigit, req.phone))
    if len(clean_phone) < 10:
        raise HTTPException(status_code=400, detail="Invalid mobile number format.")
    
    # 2. If test number, skip SMS gateway
    if clean_phone.endswith("9876543210") or clean_phone.endswith("0000"):
        return {
            "status": "success",
            "message": "OTP sent successfully (Test Mode)",
            "phone": req.phone,
            "resend_available_in_seconds": 30,
            "expires_in_seconds": 300
        }
    
    # 3. Call SMS Gateway (MSG91 / Twilio / Fast2SMS)
    # await sms_service.send_otp(phone=req.phone, otp=generated_otp)
    return {
        "status": "success",
        "message": "OTP sent successfully via SMS",
        "phone": req.phone,
        "resend_available_in_seconds": 30,
        "expires_in_seconds": 300
    }

@router.post("/verify-otp")
async def verify_otp(req: VerifyOtpRequest):
    clean_phone = "".join(filter(str.isdigit, req.phone))
    
    # Test bypass or DB OTP verification
    is_valid = (req.otp == "1234") # Replace with Redis check in production
    if not is_valid:
        raise HTTPException(status_code=400, detail="Invalid OTP code.")
    
    # Generate JWT
    token_data = {
        "sub": f"+91-{clean_phone[-10:]}",
        "customer_id": "CUST-77491",
        "exp": datetime.datetime.utcnow() + datetime.timedelta(days=30)
    }
    token = jwt.encode(token_data, SECRET_KEY, algorithm=ALGORITHM)
    
    return {
        "status": "success",
        "token_type": "Bearer",
        "access_token": token,
        "expires_in_seconds": 2592000,
        "is_new_user": False,
        "customer": {
            "customer_id": "CUST-77491",
            "name": "Kirtiman Sharma",
            "phone": f"+91-{clean_phone[-10:]}",
            "email": "kirtiman@haldiram.com",
            "tier": "PLATINUM",
            "available_points": 840,
            "points_value_inr": 210.0,
            "default_delivery_address": "Flat 402, Royal Palms, Connaught Place, New Delhi",
            "city": "Delhi NCR"
        }
    }
```

---

## 6. SMS Gateway & Indian DLT Compliance Notes

In India, TRAI (Telecom Regulatory Authority of India) requires commercial OTP SMS to be DLT-registered:

1. **Entity Registration**: Register Haldiram / Company on DLT portal (Jio / Airtel / Vodafone).
2. **Sender ID (Header)**: Recommended header: `HLDRMS` or `HLDRAM`.
3. **Approved DLT Template**:
   ```
   {#var#} is your Haldiram's verification OTP. Valid for 5 minutes. Do not share this OTP with anyone. - Haldiram's
   ```
4. **Recommended SMS Providers**:
   - **MSG91** (Fastest OTP delivery in India, dedicated SendOTP API).
   - **Twilio Verify API** (Global, high reliability).
   - **Gupshup / Fast2SMS** (Cost-effective for Indian domestic traffic).
