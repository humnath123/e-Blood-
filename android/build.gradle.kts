plugins {
    id("com.google.gms.google-services") version "4.6.0" apply false
    id("com.android.application") version "9.1.1" apply false
}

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
    afterEvaluate {
        val androidExt = project.extensions.findByName("android")
        if (androidExt != null) {
            val setMethod = androidExt.javaClass.declaredMethods.find { it.name == "setCompileSdk" }
            if (setMethod != null) {
                setMethod.isAccessible = true
                setMethod.invoke(androidExt, 37)
            }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
