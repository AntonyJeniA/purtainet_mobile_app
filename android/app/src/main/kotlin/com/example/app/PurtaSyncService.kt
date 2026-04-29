package com.mnsp.purtainetapp

import android.accounts.Account
import android.app.Service
import android.content.ContentResolver
import android.content.Intent
import android.os.Bundle
import android.os.IBinder
import android.provider.ContactsContract

class PurtaSyncService : Service() {
    companion object {
        private var syncAdapter: PurtaSyncAdapter? = null
        private val syncAdapterLock = Any()
        
        // Sync interval in seconds (e.g., every 1 hour)
        private const val SYNC_INTERVAL = 60 * 60L 

        fun setupPeriodicSync(account: Account) {
            ContentResolver.setIsSyncable(account, ContactsContract.AUTHORITY, 1)
            ContentResolver.setSyncAutomatically(account, ContactsContract.AUTHORITY, false) // Disable auto-sync
            
            /* 
            // We are disabling periodic sync as the user wants manual control via the button.
            val extras = Bundle()
            ContentResolver.requestSync(account, ContactsContract.AUTHORITY, Bundle().apply {
                putBoolean(ContentResolver.SYNC_EXTRAS_MANUAL, true)
                putBoolean(ContentResolver.SYNC_EXTRAS_EXPEDITED, true)
                putBoolean(ContentResolver.SYNC_EXTRAS_INITIALIZE, true)
            })

            ContentResolver.addPeriodicSync(
                account,
                ContactsContract.AUTHORITY,
                extras,
                SYNC_INTERVAL
            )
            */
        }
    }

    override fun onCreate() {
        synchronized(syncAdapterLock) {
            if (syncAdapter == null) {
                syncAdapter = PurtaSyncAdapter(applicationContext, true)
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? {
        return syncAdapter?.syncAdapterBinder
    }
}
