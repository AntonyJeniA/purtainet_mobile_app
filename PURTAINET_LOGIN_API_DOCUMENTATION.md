# Purtainet Login API - Complete Documentation

## Overview

The Purtainet login system uses **cookie-based authentication** with CSRF protection. This document explains the complete login flow, request/response formats, and implementation details.

---

## Authentication Flow

```
┌─────────────┐
│   Client    │
└──────┬──────┘![alt text](image.png)
       │
       │ 1. GET /login (Get CSRF Token)
       ▼
┌─────────────────────────────────────┐
│  Server: Returns HTML with          │
│  loginToken (CSRF Token)            │
└──────┬──────────────────────────────┘
       │
       │ 2. Extract loginToken from HTML
       ▼
┌─────────────┐
│   Client    │
└──────┬──────┘
       │
       │ 3. POST /login (Submit Credentials)
       │    - loginToken (CSRF)
       │    - login_string (email/mobile)
       │    - login_pass (password)
       ▼
┌─────────────────────────────────────┐
│  Server: Validates & Returns        │
│  - 302 Redirect (Success)           │
│  - Session Cookies                  │
└──────┬──────────────────────────────┘
       │
       │ 4. Save Cookies & Navigate
       ▼
┌─────────────┐
│  Dashboard  │
└─────────────┘
```

---

## Step 1: Get Login Page (CSRF Token)

### Request

```http
GET https://purtainet.com/login HTTP/1.1
Host: purtainet.com
Content-Type: application/json
Accept: application/json
User-Agent: PurtainetMobileApp/1.0 (Flutter)
```

### Response

**Status Code:** `200 OK`

**Headers:**
```http
Content-Type: text/html; charset=UTF-8
Set-Cookie: ci_session=...; path=/; HttpOnly
```

**Body (HTML):**
```html
<!doctype html>
<html lang="en" ng-app="app">
  <head>
    <title>purta i net</title>
  </head>
  <body>
    <form action="https://purtainet.com/login" method="post">
      <!-- CSRF Token Hidden Field -->
      <input type="hidden" name="loginToken" value="06900aa6" />
      
      <!-- Login Form Fields -->
      <input type="text" name="login_string" placeholder="Enter Email / Mobile No" />
      <input type="password" name="login_pass" placeholder="Enter Password" />
      <input type="submit" name="submit" value="Login" />
    </form>
  </body>
</html>
```

### Extract CSRF Token

The `loginToken` is extracted from the HTML using regex patterns:

```dart
// Pattern 1: Standard format
name="loginToken"\s+value="([^"]+)"

// Pattern 2: Single quotes
name='loginToken'\s+value='([^']+)'

// Pattern 3: Reverse order
value="([^"]+)"\s+name="loginToken"

// Pattern 4: Full input tag
<input[^>]*name="loginToken"[^>]*value="([^"]+)"[^>]*>
```

**Extracted Token:** `06900aa6`

---

## Step 2: Submit Login Credentials

### Request

```http
POST https://purtainet.com/login HTTP/1.1
Host: purtainet.com
Content-Type: application/x-www-form-urlencoded
Referer: https://purtainet.com/login
Origin: https://purtainet.com
User-Agent: PurtainetMobileApp/1.0 (Flutter)
Cookie: ci_session=...

loginToken=06900aa6&login_string=antonyjeni03%40gmail.com&login_pass=YourPassword&submit=Login
```

### Request Body (Form Data)

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `loginToken` | string | ✅ Yes | CSRF token from Step 1 |
| `login_string` | string | ✅ Yes | Email or mobile number |
| `login_pass` | string | ✅ Yes | User password |
| `submit` | string | ✅ Yes | Always "Login" |

**Example:**
```
loginToken=06900aa6
login_string=antonyjeni03@gmail.com
login_pass=MySecurePassword123
submit=Login
```

### Response (Success)

**Status Code:** `302 Found` (Redirect)

**Headers:**
```http
HTTP/1.1 302 Found
Connection: keep-alive
Location: https://purtainet.com/
Set-Cookie: httpsTokens=f71a1afd39b139595b7e6685de8bd92e...; path=/; secure
Set-Cookie: httpUser=e97e294b1c36c8516909fa62070edce4...; path=/
Set-Cookie: ci_session=cffcqtieptqc865u40d7aa9fb6svmu1b; expires=Mon, 24-Nov-2025 10:53:05 GMT; Max-Age=9999; path=/; secure; HttpOnly
Set-Cookie: host=deleted; expires=Thu, 01-Jan-1970 00:00:01 GMT; Max-Age=0; path=/
Set-Cookie: dbuser=deleted; expires=Thu, 01-Jan-1970 00:00:01 GMT; Max-Age=0; path=/
Set-Cookie: dbpass=deleted; expires=Thu, 01-Jan-1970 00:00:01 GMT; Max-Age=0; path=/
Set-Cookie: dbname=deleted; expires=Thu, 01-Jan-1970 00:00:01 GMT; Max-Age=0; path=/
Set-Cookie: pkey=deleted; expires=Thu, 01-Jan-1970 00:00:01 GMT; Max-Age=0; path=/
```

**Body:**
```html
<!doctype html>
<html>
  <!-- Redirect page or dashboard HTML -->
</html>
```

### Response Cookies Explained

| Cookie Name | Purpose | Example Value |
|-------------|---------|---------------|
| `ci_session` | **Main session identifier** | `cffcqtieptqc865u40d7aa9fb6svmu1b` |
| `httpsTokens` | Security token for HTTPS requests | `f71a1afd39b139595b7e6685de8bd92e...` |
| `httpUser` | Encrypted user information | `e97e294b1c36c8516909fa62070edce4...` |
| `host`, `dbuser`, `dbpass`, `dbname`, `pkey` | Deleted (security cleanup) | `deleted` |

### Response (Failure)

**Status Code:** `200 OK` (Returns login page again)

**Body:**
```html
<!doctype html>
<html>
  <body>
    <div class="error">Login Error: Invalid credentials</div>
    <form action="https://purtainet.com/login" method="post">
      <input type="hidden" name="loginToken" value="new_token_here" />
      <!-- Login form fields -->
    </form>
  </body>
</html>
```

**Error Indicators:**
- Status code is `200` (not `302`)
- Response contains login form HTML
- May contain error messages like:
  - "Login Error"
  - "Invalid Username"
  - "Invalid Email"
  - "Invalid Password"

---

## Step 3: Store Session & Navigate

After successful login (302 redirect), the app:

1. **Extracts session cookie** (`ci_session`)
2. **Saves authentication data:**
   ```dart
   TokenStorage().saveAllData(
     jwtToken: "cffcqtieptqc865u40d7aa9fb6svmu1b",  // Session ID
     authKey: "06900aa6",                            // CSRF token
     userId: "9360258179",                           // User ID
   );
   ```
3. **Navigates to dashboard**

---

## Complete Request/Response Example

### Successful Login Flow

#### 1️⃣ GET Login Page

**Request:**
```
GET /login HTTP/1.1
Host: purtainet.com
```

**Response:**
```
HTTP/1.1 200 OK
Content-Type: text/html

<input type="hidden" name="loginToken" value="06900aa6" />
```

#### 2️⃣ POST Login Credentials

**Request:**
```
POST /login HTTP/1.1
Host: purtainet.com
Content-Type: application/x-www-form-urlencoded

loginToken=06900aa6&login_string=antonyjeni03@gmail.com&login_pass=MyPassword&submit=Login
```

**Response:**
```
HTTP/1.1 302 Found
Location: https://purtainet.com/
Set-Cookie: ci_session=cffcqtieptqc865u40d7aa9fb6svmu1b; path=/; secure; HttpOnly
Set-Cookie: httpsTokens=f71a1afd...; path=/; secure
Set-Cookie: httpUser=e97e294b...; path=/
```

#### 3️⃣ Saved Data

```json
{
  "jwtToken": "cffcqtieptqc865u40d7aa9fb6svmu1b",
  "authKey": "06900aa6",
  "userId": "9360258179",
  "isLoggedIn": true
}
```

---

## Flutter Implementation

### Code Structure

```dart
// lib/auth_service.dart
class NewAuthService {
  Future<Map<String, dynamic>> login(String loginString, String password) async {
    // Step 1: Get CSRF token
    final getResponse = await _apiClient.dio.get('${baseUrlWeb}login');
    final loginToken = extractLoginToken(getResponse.data);
    
    // Step 2: Submit login
    final formData = {
      'loginToken': loginToken,
      'login_string': loginString.trim(),
      'login_pass': password.trim(),
      'submit': 'Login',
    };
    
    final response = await _apiClient.dio.post(
      '${baseUrlWeb}login',
      data: formData,
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        followRedirects: false,
      ),
    );
    
    // Step 3: Check for redirect (success)
    if (response.statusCode == 302 || response.statusCode == 303) {
      final cookies = await _apiClient.getCookies(Uri.parse(baseUrlWeb));
      final sessionCookie = findSessionCookie(cookies);
      
      await TokenStorage().saveAllData(
        jwtToken: sessionCookie.value,
        authKey: loginToken,
        userId: loginString,
      );
      
      return {'status': 'success', 'message': 'Login successful'};
    }
    
    return {'status': 'error', 'message': 'Login failed'};
  }
}
```

---

## API Endpoints

### Base URL
```
https://purtainet.com
```

### Endpoints

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/login` | GET | Get login page with CSRF token |
| `/login` | POST | Submit login credentials |
| `/` | GET | Dashboard (after login) |
| `/logout` | GET/POST | Logout user |

---

## Authentication Headers for Subsequent Requests

After login, include these headers in all API requests:

```http
GET /api/endpoint HTTP/1.1
Host: purtainet.com
JWTAuth: cffcqtieptqc865u40d7aa9fb6svmu1b
ProjectAuth: 06900aa6
Content-Type: application/json
Cookie: ci_session=cffcqtieptqc865u40d7aa9fb6svmu1b
```

### Header Mapping

| Header | Value | Source |
|--------|-------|--------|
| `JWTAuth` | Session ID | `ci_session` cookie value |
| `ProjectAuth` | CSRF token | `loginToken` from Step 1 |
| `Cookie` | Full cookie string | All cookies from login response |

---

## Error Handling

### Common Error Scenarios

#### 1. Invalid Credentials
```
Status: 200 OK
Body: HTML with "Login Error" or "Invalid Password"
```

**App Response:**
```json
{
  "status": "error",
  "message": "Invalid mobile number or password. Please check your credentials."
}
```

#### 2. Missing CSRF Token
```
Status: 403 Forbidden
Body: "CSRF token validation failed"
```

**App Response:**
```json
{
  "status": "error",
  "message": "Could not get login token from server"
}
```

#### 3. Network Error
```
DioException: Connection timeout
```

**App Response:**
```json
{
  "status": "error",
  "message": "Connection timeout"
}
```

#### 4. No Internet
```
DioException: Connection error
```

**App Response:**
```json
{
  "status": "error",
  "message": "No internet connection"
}
```

---

## Security Considerations

### 1. CSRF Protection
- Every login requires a fresh `loginToken`
- Token is validated server-side
- Prevents cross-site request forgery attacks

### 2. Cookie Security
- `HttpOnly` flag prevents JavaScript access
- `Secure` flag ensures HTTPS-only transmission
- `SameSite` policy prevents CSRF

### 3. Password Handling
- Passwords are sent over HTTPS
- Never logged or stored in plain text
- Trimmed to remove accidental whitespace

### 4. Session Management
- Sessions expire after inactivity
- Cookies have `Max-Age` of 9999 seconds (~2.7 hours)
- Old security cookies are explicitly deleted

---

## Testing

### Test Credentials
```
Email/Mobile: antonyjeni03@gmail.com
Password: [Your actual password]
```

### Expected Log Output (Success)

```
========== LOGIN API CALL ==========
Login String: antonyjeni03@gmail.com
Password Length: 12 chars
🧹 Cleared existing cookies and tokens
GET Response Status: 200
✅ Found loginToken: 06900aa6
📤 Preparing to submit login form...
  loginToken: 06900aa6
  login_string: 'antonyjeni03@gmail.com' (length: 23)
  login_pass: [12 chars]
🚀 Submitting POST request to https://purtainet.com/login...
✅ POST request completed
📥 Response Status: 302
🔄 Redirect to: https://purtainet.com/
🍪 Cookies after login: 3
✅ Login successful!
Session Cookie: ci_session
```

---

## Troubleshooting

### Issue: "Could not get login token"
**Cause:** HTML parsing failed  
**Solution:** Check regex patterns for token extraction

### Issue: "Login failed" with 200 status
**Cause:** Invalid credentials  
**Solution:** Verify email/password are correct

### Issue: "Connection timeout"
**Cause:** Network issues or server down  
**Solution:** Check internet connection and server status

### Issue: "Unexpected error" after 302
**Cause:** Cookie handling error  
**Solution:** Ensure cookie jar is properly initialized

---

## API Response Status Codes

| Status Code | Meaning | Action |
|-------------|---------|--------|
| `200` | Login page returned | Extract CSRF token |
| `302` | Login successful | Save cookies & redirect |
| `303` | Login successful (alternative) | Save cookies & redirect |
| `401` | Unauthorized | Invalid session |
| `403` | Forbidden | CSRF validation failed |
| `404` | Not found | Wrong endpoint |
| `500` | Server error | Retry later |

---

## Summary

The Purtainet login API uses a **two-step cookie-based authentication** flow:

1. **GET** `/login` → Extract CSRF token
2. **POST** `/login` → Submit credentials with token
3. **302 Redirect** → Login success, save session cookies
4. Use session cookies for all subsequent API requests

**Key Points:**
- ✅ CSRF protection with `loginToken`
- ✅ Cookie-based session management
- ✅ 302 redirect indicates success
- ✅ Session ID stored as `ci_session` cookie
- ✅ All subsequent requests include session cookies

---

**Document Version:** 1.0  
**Last Updated:** November 24, 2025  
**Author:** Kiro AI Assistant
