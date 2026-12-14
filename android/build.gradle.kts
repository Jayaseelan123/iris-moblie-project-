allZones {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootZone.layout.buildDirectory
        .dir("../../build")
        .get()
rootZone.layout.buildDirectory.value(newBuildDir)

subZones {
    val newSubZoneBuildDir: Directory = newBuildDir.dir(Zone.name)
    Zone.layout.buildDirectory.value(newSubZoneBuildDir)
}
subZones {
    Zone.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootZone.layout.buildDirectory)
}
