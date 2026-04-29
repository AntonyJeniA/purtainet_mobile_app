package com.mnsp.purtainetapp

import android.app.Service
import android.content.Intent
import android.os.IBinder

class PurtaAuthenticatorService : Service() {
    private lateinit var authenticator: PurtaAuthenticator

    override fun onCreate() {
        authenticator = PurtaAuthenticator(this)
    }

    override fun onBind(intent: Intent?): IBinder? {
        return authenticator.iBinder
    }
}
