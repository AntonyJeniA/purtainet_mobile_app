# Purtainet Old Login Flow (Cookie-Based) Testing Guide

This guide explains how to test the old login flow and sequentially test the Menu API using Postman, step-by-step.

### Step 1: Get the CSRF Token (The `loginToken`)
Because the old API acts like a web browser, we first need to load the login page to get a security token.

1. Open a **New Tab** in Postman.
2. Set Method to **`GET`**.
3. Set URL to: `https://purtainet.com/login`
4. Hit **Send**.
5. The response will be HTML code. Click the **Search icon** (or press Ctrl+F) in the response body and search for `loginToken`.
6. You will see a line like this: `<input type="hidden" name="loginToken" value="YOUR_TOKEN_HERE" />`
7. **Copy** that value (e.g., `06900aa6`).

---

### Step 2: Submit the Login Form
Now we submit the login details along with that token to successfully get the cookie.

1. Open another **New Tab** in Postman.
2. Set Method to **`POST`**.
3. Set URL to: `https://purtainet.com/login`
4. Go to the **Body** tab and select **`x-www-form-urlencoded`** *(This is VERY important! Do NOT select `raw` JSON here)*.
5. Add these 4 Key-Value pairs exactly as shown:
   - **`loginToken`** : *(Paste the token you copied in Step 1)*
   - **`login_string`** : `antonyjeni03@gmail.com`
   - **`login_pass`** : `Password@123`
   - **`submit`** : `Login`
6. Hit **Send**.
7. If successful, you will see a **`302 Found`** status code in Postman *(this is actually correct for the old method, it means "Redirect to Dashboard")*.
8. More importantly, click the **Cookies** link (next to the Headers tab in the response area) or look at your Postman Cookies manager. Postman has automatically saved a cookie named **`ci_session`**.

---

### Step 3: Test the Menu API (Proof!)
Now we will call the API you actually want to test. Because Postman saved the `ci_session` cookie in Step 2, it will automatically send it in this step!

1. Open another **New Tab** in Postman.
2. Set Method to **`POST`**.
3. Set URL to: `https://purtainet.com/notification_api/get_menus_shortcuts?format=json` or `https://purtainet.com/profiles_api/get_profile_pic?format=json`
4. Go to the **Headers** tab and add the custom headers your app uses:
   - **`JWTAuth`** : *(In Postman, go to your cookies, find `ci_session` for purtainet.com, and copy its value here)*
   - **`ProjectAuth`** : *(Paste the `loginToken` from Step 1 here)*
5. Hit **Send**.

### The Result 🎉
You should now receive a **`200 OK`** status with the beautiful JSON response containing all your Menus and Shortcuts!


![alt text](image-1.png)

![alt text](image-2.png)

![alt text](image-3.png)