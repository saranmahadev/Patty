package com.patty.app

import android.app.Application
import com.patty.app.data.HealthRepository
import com.patty.app.data.PattyDatabase
import com.patty.app.data.Prefs

/** Manual dependency container. No DI framework until the graph justifies one. */
class PattyApp : Application() {
    lateinit var container: AppContainer
        private set

    override fun onCreate() {
        super.onCreate()
        container = AppContainer(this)
    }
}

class AppContainer(app: Application) {
    val database: PattyDatabase = PattyDatabase.create(app)
    val repository = HealthRepository(database)
    val prefs = Prefs(app)
}
