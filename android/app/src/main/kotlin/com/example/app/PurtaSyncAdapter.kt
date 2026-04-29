package com.mnsp.purtainetapp

import android.accounts.Account
import android.content.AbstractThreadedSyncAdapter
import android.content.ContentProviderClient
import android.content.Context
import android.content.SyncResult
import android.os.Bundle
import android.provider.ContactsContract
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL

class PurtaSyncAdapter @JvmOverloads constructor(
    context: Context,
    autoInitialize: Boolean,
    allowParallelSyncs: Boolean = false
) : AbstractThreadedSyncAdapter(context, autoInitialize, allowParallelSyncs) {

    private val TAG = "PurtaSyncAdapter"
    private val BASE_URL = "https://purtainet.com/"

    override fun onPerformSync(
        account: Account?,
        extras: Bundle?,
        authority: String?,
        provider: ContentProviderClient?,
        syncResult: SyncResult?
    ) {
        Log.d(TAG, "Starting Background Sync for ${account?.name}")
        val results = performManualSync(account)
        val failedCount = results["failed"] as? Int ?: 0
        val successCount = results["success"] as? Int ?: 0
        
        if (failedCount > 0) {
            syncResult?.stats?.numIoExceptions = (syncResult?.stats?.numIoExceptions ?: 0) + failedCount.toLong()
        }
        Log.d(TAG, "Background Sync for ${account?.name} completed with Success: $successCount, Failed: $failedCount")
    }

    /**
     * Public method to trigger sync manually and get results
     * Returns a map with "success" and "failed" counts
     */
    fun performManualSync(account: Account?, existingNamesOnServer: List<String> = emptyList()): Map<String, Any> {
        val results = mutableMapOf<String, Any>(
            "success" to 0, 
            "failed" to 0, 
            "alreadyExists" to 0, 
            "successNames" to mutableListOf<String>(),
            "existingNames" to mutableListOf<String>()
        )
        try {
            // 1. Get tokens from SharedPreferences
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val jwtToken = prefs.getString("flutter.jwt_token", null)
            val pAuthKey = prefs.getString("flutter.p_auth_key", "35b22add")

            if (jwtToken == null) {
                Log.w(TAG, "Sync aborted: No JWT token found.")
                return results
            }

            // 2. Query contacts on device
            val contactsToSync = scanPurtaContacts(account)
            if (contactsToSync.length() == 0) {
                Log.d(TAG, "No phone contacts found to sync.")
                return results
            }

            Log.d(TAG, "Manual Sync: Found ${contactsToSync.length()} contacts. Existing count: ${existingNamesOnServer.size}")

            // 3. Upload to Server with existing names list for smart check
            return uploadContactsWithResults(jwtToken, pAuthKey ?: "35b22add", contactsToSync, existingNamesOnServer)

        } catch (e: Exception) {
            Log.e(TAG, "Manual Sync failed: ${e.message}")
        }
        return results
    }

    private fun scanPurtaContacts(account: Account?): JSONArray {
        val jsonArray = JSONArray()
        val resolver = context.contentResolver
        
        // TOTAL SYNC: Query all RawContacts on the device regardless of account
        // This makes ALL phone contacts appear in the Purtainet App
        val cursor = resolver.query(
            ContactsContract.RawContacts.CONTENT_URI,
            arrayOf(ContactsContract.RawContacts._ID),
            "${ContactsContract.RawContacts.DELETED} = 0",
            null,
            null
        )

        cursor?.use { 
            while (it.moveToNext()) {
                val rawContactId = it.getLong(0)
                val contactData = fetchContactData(rawContactId)
                // Only add if there is a name and phone number
                if (contactData != null && contactData.has("phone_no") && contactData.getString("phone_no").isNotBlank()) {
                    jsonArray.put(contactData)
                }
            }
        }

        return jsonArray
    }

    private fun fetchContactData(rawContactId: Long): JSONObject? {
        val resolver = context.contentResolver
        val dataCursor = resolver.query(
            ContactsContract.Data.CONTENT_URI,
            arrayOf(
                ContactsContract.Data.MIMETYPE,
                ContactsContract.CommonDataKinds.StructuredName.DISPLAY_NAME,
                ContactsContract.CommonDataKinds.Phone.NUMBER,
                ContactsContract.CommonDataKinds.Email.ADDRESS,
                ContactsContract.CommonDataKinds.StructuredName.GIVEN_NAME,
                ContactsContract.CommonDataKinds.StructuredName.FAMILY_NAME
            ),
            "${ContactsContract.Data.RAW_CONTACT_ID} = ?",
            arrayOf(rawContactId.toString()),
            null
        )

        var name: String? = null
        var phone: String? = null
        var email: String? = ""

        dataCursor?.use {
            while (it.moveToNext()) {
                val mimeType = it.getString(0)
                when (mimeType) {
                    ContactsContract.CommonDataKinds.StructuredName.CONTENT_ITEM_TYPE -> {
                        val displayName = it.getString(1)
                        val firstName = it.getString(4)
                        val lastName = it.getString(5)
                        name = displayName ?: "${firstName ?: ""} ${lastName ?: ""}".trim()
                    }
                    ContactsContract.CommonDataKinds.Phone.CONTENT_ITEM_TYPE -> {
                        phone = it.getString(2)
                    }
                    ContactsContract.CommonDataKinds.Email.CONTENT_ITEM_TYPE -> {
                        email = it.getString(3) ?: ""
                    }
                }
            }
        }

        if (!name.isNullOrBlank() || !phone.isNullOrBlank()) {
            val json = JSONObject()
            
            // SANITIZATION: Server is very picky.
            // 1. Clean Phone: Strip non-digits AND take only last 10 digits (removes country codes like 91)
            var cleanPhone = phone?.replace(Regex("[^0-9]"), "") ?: ""
            if (cleanPhone.length > 10) {
                cleanPhone = cleanPhone.substring(cleanPhone.length - 10)
            }
            
            // 2. Clean Name: Remove emojis/special characters that cause SQL errors
            val cleanName = name?.replace(Regex("[^\\x00-\\x7F]"), "")?.trim() ?: "Unnamed"
            
            // 3. Email: We no longer auto-generate emails as per user request.
            // We only send it if it already exists on the device.
            val finalEmail = if (email.isNullOrBlank() || !email.contains("@")) "" else email

            // Only sync if we have a real 10-digit phone number
            if (cleanPhone.length == 10) {
                json.put("name", if (cleanName.isBlank()) "User ${cleanPhone.takeLast(4)}" else cleanName)
                json.put("phone_no", cleanPhone)
                json.put("email", finalEmail)
                return json
            } else {
                Log.w("PurtaSync", "Skipping $name: Phone '$phone' is not a 10-digit mobile number.")
            }
        }
        return null
    }

    private fun uploadContactsWithResults(
        token: String, 
        pAuth: String, 
        contacts: JSONArray, 
        existingNamesOnServer: List<String>
    ): Map<String, Any> {
        val results = mutableMapOf<String, Any>(
            "success" to 0, 
            "failed" to 0, 
            "alreadyExists" to 0,
            "deletedExists" to 0,
            "successNames" to mutableListOf<String>(),
            "deletedNames" to mutableListOf<String>(),
            "errorList" to mutableListOf<Map<String, String>>()
        )
        if (contacts.length() == 0) return results
        
        var successCount = 0
        var errorCount = 0
        var existingCount = 0
        var deletedCount = 0
        val successNames = mutableListOf<String>()
        val existingNames = mutableListOf<String>()
        val deletedNames = mutableListOf<String>()
        val errorList = mutableListOf<Map<String, String>>()
        
        val existingSet = existingNamesOnServer.map { it.lowercase().trim() }.toSet()
        
        for (i in 0 until contacts.length()) {
            val contact = contacts.getJSONObject(i)
            val rawName = contact.optString("name", "")
            val name = rawName.lowercase().trim()
            
            if (existingSet.contains(name) && name.isNotEmpty()) {
                existingCount++
                existingNames.add(rawName)
                continue
            }

            val response = trySingleUpload(token, pAuth, contact)
            val responseBody = response.second.lowercase()
            val isSuccess = response.first
            
            val category = when {
                responseBody.contains("deleted list") -> "DELETED"
                responseBody.contains("already") || responseBody.contains("exist") || 
                responseBody.contains("duplicate") || responseBody.contains("update") ||
                responseBody.contains("sync") || responseBody.contains("save") ||
                responseBody.contains("found") || responseBody.contains("record") -> "EXISTING"
                responseBody.contains("added") || responseBody.contains("created") || 
                responseBody.contains("new") -> "NEW"
                isSuccess -> "NEW"
                else -> "FAILED"
            }

            when (category) {
                "DELETED" -> {
                    deletedCount++
                    deletedNames.add(rawName)
                }
                "EXISTING" -> {
                    existingCount++
                    existingNames.add(rawName)
                }
                "NEW" -> {
                    successCount++
                    successNames.add(rawName)
                }
                else -> {
                    errorCount++
                    val reason = when {
                        responseBody.contains("email") -> "Invalid Email"
                        responseBody.contains("phone") -> "Invalid Phone"
                        responseBody.contains("required") -> "Missing Data"
                        else -> "Server Rejected"
                    }
                    errorList.add(mapOf("name" to rawName, "reason" to reason))
                }
            }
        }
        
        results["success"] = successCount
        results["failed"] = errorCount
        results["alreadyExists"] = existingCount
        results["deletedExists"] = deletedCount
        results["successNames"] = successNames
        results["existingNames"] = existingNames
        results["deletedNames"] = deletedNames
        results["errorList"] = errorList
        return results
    }

    private fun trySingleUpload(token: String, pAuth: String, contact: JSONObject): Pair<Boolean, String> {
        var conn: HttpURLConnection? = null
        try {
            val url = URL("${BASE_URL}contacts_api/create?format=json")
            conn = url.openConnection() as HttpURLConnection
            conn.requestMethod = "POST"
            conn.doOutput = true
            conn.connectTimeout = 10000
            conn.readTimeout = 15000
            
            conn.setRequestProperty("Content-Type", "application/json")
            conn.setRequestProperty("Accept", "application/json")
            conn.setRequestProperty("JWTAuth", token)
            conn.setRequestProperty("ProjectAuth", pAuth)
            conn.setRequestProperty("Cookie", "ci_session=$token")
            conn.setRequestProperty("Referer", BASE_URL)

            OutputStreamWriter(conn.outputStream).use { it.write(contact.toString()) }

            val responseCode = conn.responseCode
            val body = if (responseCode in 200..299) {
                conn.inputStream.bufferedReader().use { it.readText() }
            } else {
                conn.errorStream?.bufferedReader()?.use { it.readText() } ?: "Error $responseCode"
            }

            val isSuccess = responseCode in 200..299 && body.contains("\"success\":true", ignoreCase = true)
            return Pair(isSuccess, body)
        } catch (e: Exception) {
            return Pair(false, e.message ?: "Unknown error")
        } finally {
            conn?.disconnect()
        }
    }
}
