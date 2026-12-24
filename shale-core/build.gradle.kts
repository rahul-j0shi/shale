// shale-core — the LSM storage engine.
//
// N1 / java-style.md §1: this module has ZERO runtime dependencies. It compiles against
// the JDK and nothing else, and must never depend on any ShaleDB module or on any
// SQL, networking or protocol code. That boundary is the architectural point of the
// project (CLAUDE.md §2). Test-scope tooling only, from the allowlist.

dependencies {
    testImplementation(libs.assertj)
    testImplementation(libs.jqwik)
}

// The engine depends on nothing but the JDK. Checkstyle sees a banned import, but not a dependency
// added to this file, so this check resolves the runtime graph and fails if anything is on it.
val runtimeDependencyNames =
    configurations.named("runtimeClasspath").flatMap { configuration ->
        provider {
            configuration.incoming.artifacts.artifacts.map {
                it.id.componentIdentifier.displayName
            }
        }
    }

val verifyNoRuntimeDependencies =
    tasks.register("verifyNoRuntimeDependencies") {
        group = "verification"
        description = "Asserts N1: shale-core resolves zero runtime dependencies."
        val names = runtimeDependencyNames
        doLast {
            val found = names.get()
            require(found.isEmpty()) {
                "N1 violated: shale-core must have zero runtime dependencies, but resolved " +
                    "${found.size}: $found. The engine compiles against the JDK and nothing " +
                    "else (java-style.md §1). Adding one requires an ADR amending the allowlist."
            }
        }
    }

tasks.named("check") { dependsOn(verifyNoRuntimeDependencies) }

// Lets an application use the engine before any public release: `./gradlew
// :shale-core:publishToMavenLocal` installs dev.shale:shale-core into ~/.m2, and a project then
// depends on it like any library (documentation/guides/embedding-shale.md). maven-publish is part
// of Gradle, not a dependency; the published artifact still has zero runtime dependencies (N1).
apply(plugin = "maven-publish")

extensions.configure<JavaPluginExtension> { withSourcesJar() }

extensions.configure<PublishingExtension> {
    publications {
        create<MavenPublication>("maven") {
            from(components["java"])
            pom {
                name.set("shale-core")
                description.set("Shale: a hand-written LSM-tree storage engine with zero runtime dependencies.")
            }
        }
    }
}
