package com.pronto.realworld

import android.content.Context
import android.os.Bundle
import androidx.appcompat.app.AppCompatActivity
import com.pronto.omnishell.QuickJsOmnishellEngine
import com.pronto.omnishell.android.AndroidSqlDatabase
import com.pronto.omnishell.android.OmnishellDiv2ViewHost
import com.pronto.omnishell.bridge.NetworkBridge
import com.pronto.omnishell.bridge.StorageBridge
import com.pronto.omnishell.divkit.OmnishellDivKitHost
import com.pronto.omnishell.storage.SqliteKeyValueStore

class MainActivity : AppCompatActivity() {
    private lateinit var storageBridge: StorageBridge
    private lateinit var networkBridge: NetworkBridge
    private lateinit var engine: QuickJsOmnishellEngine
    private lateinit var div2Host: OmnishellDiv2ViewHost

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val db = AndroidSqlDatabase(openOrCreateDatabase("realworld.db", Context.MODE_PRIVATE, null))
        val kv = SqliteKeyValueStore(db)
        storageBridge = StorageBridge(kv, db)
        networkBridge = NetworkBridge()

        val divKitHost = OmnishellDivKitHost()
        val script = assets.open("realworld_bundle.js").bufferedReader().use { it.readText() }
        engine = QuickJsOmnishellEngine(
            networkBridge = networkBridge,
            storageBridge = storageBridge,
            initialScript = script,
            origin = "https://realworld.bonisoft3.com"
        )
        div2Host = OmnishellDiv2ViewHost(
            host = divKitHost,
            onAction = { actionUri -> engine.dispatchAction(actionUri) }
        )
        engine.onAstChanged = { ast ->
            runOnUiThread {
                if (divKitHost.render(ast) { uri -> engine.dispatchAction(uri) }) {
                    div2Host.applyCard(ast)
                }
            }
        }
        setContentView(div2Host.mountView(this))
        engine.start()
    }

    override fun onDestroy() {
        if (::div2Host.isInitialized) div2Host.destroy()
        if (::engine.isInitialized) engine.close()
        super.onDestroy()
    }
}
