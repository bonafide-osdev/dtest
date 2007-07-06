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

    // Say something that auth doesn't understand
    auth_packet ap = { type: 0x13511351 };
    if (!find_auth().send((&ap)[0 .. 1]))
        printf("D-Test: Couldn't talk to auth\n");
    return 0;
}
