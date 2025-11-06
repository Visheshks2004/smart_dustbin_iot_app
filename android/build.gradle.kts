

buildscript {
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        // Android Gradle Plugin
        classpath("com.android.tools.build:gradle:8.6.1")

        // Firebase Google Services plugin (needed for google-services.json)
        classpath("com.google.gms:google-services:4.4.2")

        // NOTE: Do not place your app dependencies here; they belong in individual module build.gradle files
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// This part manages unified build directories (safe to keep)
val newBuildDir = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.set(newBuildDir)

subprojects {
    val newSubprojectBuildDir = newBuildDir.dir(project.name)
    layout.buildDirectory.set(newSubprojectBuildDir)
}

subprojects {
    evaluationDependsOn(":app")
}

// Clean task to remove old builds
tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}


