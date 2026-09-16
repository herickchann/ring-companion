package com.anotherbyte.colmi_portal

import io.flutter.embedding.android.FlutterFragmentActivity

// Health Connect drives its permission sheet through
// `registerForActivityResult`, which needs a ComponentActivity. FlutterActivity
// is not one; FlutterFragmentActivity is.
class MainActivity : FlutterFragmentActivity()
