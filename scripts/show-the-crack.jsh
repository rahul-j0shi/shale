// Shows a known bug in Shale: one damaged bit can make saved notes vanish without a warning.
// It saves 12 notes, then flips every bit of the log, one at a time, and opens Shale after each flip.
// Run it as documentation/story.md says. It works in a temporary folder, for under a minute.

import dev.shale.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;

byte[] bytes(String s) { return s.getBytes(StandardCharsets.UTF_8); }

void empty(Path dir) throws IOException {
  Files.createDirectories(dir);
  try (Stream<Path> files = Files.list(dir)) {
    for (Path file : files.toList()) Files.delete(file);
  }
}

int notes = 12;

/** Which notes come back, as one 1 or 0 for each note. Throws if Shale refuses to open. */
String notesIn(Path dir) throws IOException {
  StringBuilder found = new StringBuilder();
  try (Shale db = Shale.open(dir, Clock.system(), Metrics.NOOP)) {
    for (int i = 1; i <= notes; i++) {
      byte[] value = db.get(bytes("note-%02d".formatted(i)));
      found.append(Arrays.equals(value, bytes("message number " + i)) ? '1' : '0');
    }
  }
  return found.toString();
}

Path root = Files.createTempDirectory("shale-crack");
Path saved = root.resolve("saved");
Path damaged = root.resolve("damaged");
Files.createDirectories(saved);

// Copy the log while Shale is open, so it is as a crash would leave it.
byte[] log;
String logName;
try (Shale db = Shale.open(saved, Clock.system(), Metrics.NOOP)) {
  for (int i = 1; i <= notes; i++) {
    db.put(bytes("note-%02d".formatted(i)), bytes("message number " + i), Durability.SYNC);
  }
  try (Stream<Path> files = Files.list(saved)) {
    Path file = files.filter(f -> f.toString().endsWith(".wal")).findFirst().orElseThrow();
    logName = file.getFileName().toString();
    log = Files.readAllBytes(file);
  }
}

int refused = 0;
int harmless = 0;
int lost = 0;
String firstLoss = "";
for (int bit = 0; bit < log.length * 8; bit++) {
  byte[] copy = log.clone();
  copy[bit / 8] ^= (byte) (1 << (bit % 8));
  empty(damaged);
  Files.write(damaged.resolve(logName), copy);
  try {
    String found = notesIn(damaged);
    if (found.contains("0")) {
      if (lost++ == 0) {
        firstLoss = "byte " + bit / 8 + ", bit " + bit % 8 + ": " + found.replace("0", "").length() + " of " + notes + " notes left";
      }
    } else {
      harmless++;
    }
  } catch (CorruptionException e) {
    refused++;
  }
}

System.out.println("Bits flipped, one at a time:        " + log.length * 8);
System.out.println("Shale noticed and refused to open:  " + refused);
System.out.println("Harmless, every note came back:     " + harmless);
System.out.println("Notes gone, and no warning:         " + lost);
System.out.println("The first loss: " + firstLoss);
/exit
