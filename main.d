import core.stdc.stdio : debug_printf;
import core.sys.bfos.os : set_description;
import os.ipc;

/// auth/auth.h's auth_packet, without its data
struct auth_packet
{
    uint type;
    ushort data_length;
}

/// auth's the first to say something (it's what loader told it about us)
IPC find_auth()
{
    ubyte[128] message;
    cap_id from;
    new IPCListener().recv(from, message);
    return new IPC(from);
}

int main()
{
    set_description("D-Test");
    debug_printf("IM D, nice to meet you\n");

    debug_printf("Testing array allocation\n");
    int[] test1;
    debug_printf("That works, lets try something more interesting\n");
    test1.length = test1.length + 1;
    debug_printf(".... and now\n");
    int[string] test2;
    test2["Scott"] = 123;
    if (test1.length != 1 || test1[0] != 0 || test2["Scott"] != 123)
    {
        debug_printf("D FAILED\n");
        return 1;
    }
    debug_printf("Im happy\n");

    // Say something that auth doesn't understand
    auth_packet ap = { type: 0x13511351 };
    if (!find_auth().send((&ap)[0 .. 1]))
        debug_printf("D-Test: Couldn't talk to auth\n");
    return 0;
}
