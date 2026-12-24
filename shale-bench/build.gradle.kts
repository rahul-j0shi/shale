// shale-bench: the speed tests. They live in src/jmh/java and run with `./gradlew :shale-bench:jmh`.
//   -PjmhIncludes=Varints   runs only the benchmarks whose name matches
//   -PjmhQuick              one fork and one short round: shows that they run, not how fast Shale is

plugins {
    id("me.champeau.jmh") version "0.7.2"
}

jmh {
    jmhVersion = libs.versions.jmh
    providers.gradleProperty("jmhIncludes").orNull?.let { includes.add(it) }
    if (providers.gradleProperty("jmhQuick").isPresent) {
        fork = 1
        warmupIterations = 1
        warmup = "1s"
        iterations = 1
        timeOnIteration = "1s"
    }
}

dependencies {
    jmh(project(":shale-core"))
}
