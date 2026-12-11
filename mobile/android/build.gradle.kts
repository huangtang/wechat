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
    afterEvaluate {
        val android = extensions.findByName("android") ?: return@afterEvaluate
        try {
            val setCompileSdkVersion = android.javaClass.methods.find {
                it.name == "setCompileSdkVersion" && it.parameterTypes.size == 1
            }
            if (setCompileSdkVersion != null) {
                setCompileSdkVersion.invoke(android, 36)
            } else {
                val setCompileSdk = android.javaClass.methods.find {
                    it.name == "setCompileSdk" && it.parameterTypes.size == 1
                }
                setCompileSdk?.invoke(android, 36)
            }
        } catch (_: Throwable) {
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
