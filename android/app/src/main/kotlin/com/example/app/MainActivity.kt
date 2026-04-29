package com.mnsp.purtainetapp

import android.accounts.Account
import android.accounts.AccountManager
import android.content.ContentProviderOperation
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.provider.ContactsContract
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val LAUNCHER_CHANNEL = "com.mnsp.purtainetapp/launcher"
    private val WEBVIEW_CHANNEL = "com.mnsp.purtainetapp/webview"
    private val CONTACT_CHANNEL = "com.mnsp.purtainetapp/contact_intent"
    private val ACCOUNT_CHANNEL = "com.mnsp.purtainetapp/account"

    private var pendingName: String? = null
    private var pendingPhone: String? = null

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        if (intent == null) return
        
        android.util.Log.d("PurtaIntent", "Action: ${intent.action}, Type: ${intent.type}")
        
        // Print all extras for debugging in logcat
        intent.extras?.let { extras ->
            for (key in extras.keySet()) {
                android.util.Log.d("PurtaIntent", "Extra: $key = ${extras.get(key)}")
            }
        }

        if (intent.action == Intent.ACTION_INSERT || intent.action == "android.intent.action.INSERT") {
            // Try all common keys for phone
            pendingPhone = intent.getStringExtra(ContactsContract.Intents.Insert.PHONE) 
                ?: intent.getStringExtra("phone") 
                ?: intent.getStringExtra("phone_number")
                ?: intent.getStringExtra(Intent.EXTRA_PHONE_NUMBER)
            
            // Try all common keys for name
            pendingName = intent.getStringExtra(ContactsContract.Intents.Insert.NAME)
                ?: intent.getStringExtra("name")
        } else if (intent.action == Intent.ACTION_SEND && intent.type == "text/plain") {
            val text = intent.getStringExtra(Intent.EXTRA_TEXT)
            if (text != null && text.length >= 7 && text.any { it.isDigit() }) {
                pendingPhone = text
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // URL Launcher Channel (opens in external browser)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LAUNCHER_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "openUrl" -> {
                    val url = call.argument<String>("url")
                    if (url != null) {
                        try {
                            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("OPEN_ERROR", "Failed to open URL: ${e.message}", null)
                        }
                    } else {
                        result.error("INVALID_URL", "URL is null", null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // Native WebView Channel (opens in-app WebView)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WEBVIEW_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "openWebView" -> {
                    val url = call.argument<String>("url")
                    val cookies = call.argument<String>("cookies")
                    val title = call.argument<String>("title")
                    
                    if (url != null) {
                        try {
                            val intent = Intent(this, NativeWebViewActivity::class.java).apply {
                                putExtra("url", url)
                                putExtra("cookies", cookies ?: "")
                                putExtra("title", title ?: "Image Viewer")
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("WEBVIEW_ERROR", "Failed to open WebView: ${e.message}", null)
                        }
                    } else {
                        result.error("INVALID_URL", "URL is null", null)
                    }
                }
                "isAvailable" -> {
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        // Contact Intent Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CONTACT_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getPendingContact" -> {
                    val data = mutableMapOf<String, String?>()
                    data["name"] = pendingName
                    data["phone"] = pendingPhone
                    result.success(data)
                    
                    // Clear after consumed
                    pendingName = null
                    pendingPhone = null
                }
                else -> result.notImplemented()
            }
        }

        // Account Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ACCOUNT_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "createAccount" -> {
                    val name = call.argument<String>("name") ?: "purtainet"
                    try {
                        val accountManager = AccountManager.get(this)
                        
                        // CLEANUP: If we have old accounts of the same type but different name (like "Purta User"), remove them!
                        val existingAccounts = accountManager.getAccountsByType("com.mnsp.purtainetapp")
                        for (oldAccount in existingAccounts) {
                            if (oldAccount.name != name) {
                                // removeAccount is deprecated in later APIs but still works for sync cleanup
                                accountManager.removeAccount(oldAccount, null, null)
                            }
                        }

                        val account = Account(name, "com.mnsp.purtainetapp")
                        if (accountManager.addAccountExplicitly(account, null, null)) {
                            PurtaSyncService.setupPeriodicSync(account)
                            ContentResolver.setIsSyncable(account, "contacts", 1)
                            ContentResolver.setSyncAutomatically(account, "contacts", true)
                            createWelcomeContact(account)
                            result.success(true)
                        } else {
                            // If it exists with the correct name, just ensure it's synced
                            PurtaSyncService.setupPeriodicSync(account)
                            createWelcomeContact(account)
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        result.error("ACCOUNT_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // Sync Channel for Manual Trigger
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mnsp.purtainetapp/sync").setMethodCallHandler { call, result ->
            when (call.method) {
                "manualSync" -> {
                    val existingNames = call.argument<List<String>>("existingNames") ?: emptyList()
                    Thread {
                        try {
                            val accountManager = AccountManager.get(this)
                            val accounts = accountManager.getAccountsByType("com.mnsp.purtainetapp")
                            if (accounts.isNotEmpty()) {
                                // Run the sync adapter logic manually
                                val adapter = PurtaSyncAdapter(this, true)
                                val counts = adapter.performManualSync(accounts[0], existingNames)
                                runOnUiThread {
                                    result.success(counts)
                                }
                            } else {
                                runOnUiThread {
                                    result.error("NO_ACCOUNT", "Please log in first to enable sync.", null)
                                }
                            }
                        } catch (e: Exception) {
                            runOnUiThread {
                                result.error("SYNC_ERROR", e.message, null)
                            }
                        }
                    }.start()
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun createWelcomeContact(account: Account) {
        val resolver = contentResolver
        
        // Check if welcome contact already exists to avoid duplicates
        val cursor = resolver.query(
            ContactsContract.RawContacts.CONTENT_URI,
            arrayOf(ContactsContract.RawContacts._ID),
            "${ContactsContract.RawContacts.ACCOUNT_NAME} = ? AND ${ContactsContract.RawContacts.ACCOUNT_TYPE} = ?",
            arrayOf(account.name, account.type),
            null
        )
        
        val count = cursor?.count ?: 0
        cursor?.close()
        
        if (count > 0) return // Already initialized

        val ops = ArrayList<ContentProviderOperation>()

        // 1. Add RawContact
        ops.add(ContentProviderOperation.newInsert(ContactsContract.RawContacts.CONTENT_URI)
            .withValue(ContactsContract.RawContacts.ACCOUNT_TYPE, account.type)
            .withValue(ContactsContract.RawContacts.ACCOUNT_NAME, account.name)
            .build())

        // 2. Add Name
        ops.add(ContentProviderOperation.newInsert(ContactsContract.Data.CONTENT_URI)
            .withValueBackReference(ContactsContract.Data.RAW_CONTACT_ID, 0)
            .withValue(ContactsContract.Data.MIMETYPE, ContactsContract.CommonDataKinds.StructuredName.CONTENT_ITEM_TYPE)
            .withValue(ContactsContract.CommonDataKinds.StructuredName.DISPLAY_NAME, "Purtainet App")
            .build())

        // 3. Add Phone
        ops.add(ContentProviderOperation.newInsert(ContactsContract.Data.CONTENT_URI)
            .withValueBackReference(ContactsContract.Data.RAW_CONTACT_ID, 0)
            .withValue(ContactsContract.Data.MIMETYPE, ContactsContract.CommonDataKinds.Phone.CONTENT_ITEM_TYPE)
            .withValue(ContactsContract.CommonDataKinds.Phone.NUMBER, "Purtainet Support")
            .withValue(ContactsContract.CommonDataKinds.Phone.TYPE, ContactsContract.CommonDataKinds.Phone.TYPE_WORK)
            .build())

        try {
            resolver.applyBatch(ContactsContract.AUTHORITY, ops)
            android.util.Log.d("PurtaSync", "Welcome contact created for visibility.")
        } catch (e: Exception) {
            android.util.Log.e("PurtaSync", "Failed to create welcome contact: ${e.message}")
        }
    }
}
