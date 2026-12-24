package dev.shale.bench.micro;

import dev.shale.internal.coding.Varints;
import java.util.concurrent.TimeUnit;
import org.openjdk.jmh.annotations.Benchmark;
import org.openjdk.jmh.annotations.BenchmarkMode;
import org.openjdk.jmh.annotations.Mode;
import org.openjdk.jmh.annotations.OutputTimeUnit;
import org.openjdk.jmh.annotations.Param;
import org.openjdk.jmh.annotations.Scope;
import org.openjdk.jmh.annotations.Setup;
import org.openjdk.jmh.annotations.State;

/** Times encoding and decoding one number that takes 1, 5 or 10 bytes. */
@State(Scope.Thread)
@BenchmarkMode(Mode.AverageTime)
@OutputTimeUnit(TimeUnit.NANOSECONDS)
public class VarintsBenchmark {

  /** How many bytes the number takes once it is encoded. */
  @Param({"1", "5", "10"})
  private int encodedBytes;

  private final byte[] target = new byte[10];
  private long value;
  private byte[] encoded;

  /** Picks the smallest number that takes {@code encodedBytes} bytes. */
  @Setup
  public void prepare() {
    value = encodedBytes == 1 ? 1 : 1L << (7 * (encodedBytes - 1));
    encoded = new byte[Varints.size(value)];
    Varints.put(encoded, 0, value);
    if (encoded.length != encodedBytes) {
      throw new IllegalStateException(value + " takes " + encoded.length + " bytes");
    }
  }

  /** Encodes the number into an array that is reused. */
  @Benchmark
  public int encode() {
    return Varints.put(target, 0, value);
  }

  /** Decodes the number. */
  @Benchmark
  public Varints.Decoded decode() {
    return Varints.get(encoded, 0);
  }
}
