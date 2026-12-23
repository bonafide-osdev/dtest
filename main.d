import core.stdc.stdio : printf;
import core.sys.bfos.os : set_description;
import os.ipc;

/// auth/auth.h's auth_packet, without its data
struct auth_packet
{
    uint type;
    uint data_length;
}

/// Something to put in an array
class tester
{
    private int a, b;

    this(int a, int b)
    {
        this.a = a;
        this.b = b;
    }

    int getA() const
    {
        return a;
    }

    int getB() const
    {
        return b;
    }
}

__gshared bool constructed;
__gshared tester kept; /// (the garbage collector has to look here)

shared static this()
{
    constructed = true;
}

class TestException : Exception
{
    int number;

    this(int number)
    {
        super("a test");
        this.number = number;
    }
}

/// Things that the runtime finds by looking at the program, which can be in
/// different files (libd.so). Returns what doesn't work, or null
string testRuntime()
{
    import core.memory : GC;
    import core.exception : RangeError;

    if (!constructed)
        return "module constructors";

    // The program's own exception, through one of its functions
    static void thrower(int number)
    {
        throw new TestException(number);
    }
    bool cleaned;
    int caught;
    try
    {
        scope (exit) cleaned = true;
        thrower(42);
    }
    catch (Exception e)
    {
        if (auto t = cast(TestException) e)
            caught = t.number;
    }
    if (caught != 42 || !cleaned)
        return "exceptions";

    // The runtime's, which starts in there
    bool found;
    int[string] empty;
    try
    {
        caught = empty["nothing"];
    }
    catch (RangeError e)
    {
        found = true;
    }
    if (!found)
        return "the runtime's exceptions";

    // What's only in a global is kept, and the rest is used again
    kept = new tester(5, 6);
    foreach (i; 0 .. 20)
    {
        foreach (j; 0 .. 1000)
            new tester(i, j);
        GC.collect();
    }
    if (kept.getA() != 5 || kept.getB() != 6)
        return "keeping things";
    if (GC.stats().usedSize > 256 * 1024)
        return "collecting garbage";

    // Types are the same ones wherever they're used
    Object o = kept;
    if (typeid(o) !is typeid(tester) || typeid(int[]) != typeid(int[]) || cast(TestException) o)
        return "types";
    return null;
}

/// auth's the first to say something (it's what loader told it about us)
IPC find_auth()
{
    ubyte[128] message;
    cap_id from;
    auto listener = new IPCListener;
    while (listener.recv(from, message) == 0)
    {
        // (NPM's doesn't wait yet)
    }
    return new IPC(from);
}

int main()
{
    set_description("D-Test");
    printf("IM D, nice to meet you\n");

    printf("Testing array allocation\n");
    int[] test1;
    printf("That works, lets try something more interesting\n");
    test1.length = test1.length + 1;
    printf(".... and now\n");
    int[string] test2;
    test2["Scott"] = 123;
    if (test1.length != 1 || test1[0] != 0 || test2["Scott"] != 123)
    {
        printf("D FAILED\n");
        return 1;
    }
    printf("Im happy (or not so)\n");

    // An array of classes, which starts empty
    tester[string] test;
    if (!("a" in test))
        test["a"] = new tester(1, 2);
    if (test.length != 1 || test["a"].getA() != 1 || test["a"].getB() != 2 || "b" in test)
    {
        printf("D FAILED\n");
        return 1;
    }
    printf("Now i'm happy\n");

    if (auto what = testRuntime())
    {
        printf("D FAILED: %.*s\n", cast(int) what.length, what.ptr);
        return 1;
    }
    printf("D-Test: exceptions, garbage collection and types work\n");

    // Say something that auth doesn't understand
    auth_packet ap = { type: 0x13511351 };
    if (!find_auth().send((&ap)[0 .. 1]))
        printf("D-Test: Couldn't talk to auth\n");
    return 0;
}
