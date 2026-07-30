allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

// Force firebase-messaging 24.1.2 so FlutterFire BOM 34+ (messaging 25.x) cannot
// reintroduce deprecated getToken/deleteToken/onNewToken into :firebase_messaging.
// See packages/firebase_messaging and packages/README.md.
subprojects {
    configurations.configureEach {
        resolutionStrategy {
            force("com.google.firebase:firebase-messaging:24.1.2")
        }
    }
}

// Java 8 obsolete javac warnings from geolocator_android /
// google_api_availability_android are fixed via path overrides that set
// android.compileOptions to Java 17 (see pubspec.yaml dependency_overrides
// and packages/). Mutating JavaCompile source/target from this root script
// either loses to AGP, conflicts with evaluationDependsOn(":app"), or breaks
// the Android bootclasspath under AGP 9 — do not reintroduce that here.

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
