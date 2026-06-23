const std = @import("std");

const cesar = struct {
    alphabet: []const u8,

    fn init() cesar {
        const lower = "abcdefghijklmnopqrstuvwxyz";
        // const upper =  "ABCDEFGHIJKLMNOPQRSTUVWXYZ";

        return cesar {
            .alphabet = lower 
        };
    } 

    fn get_index(self: cesar, char: u8) usize {
        const alphabet = self.alphabet;     

        for(0..alphabet.len) |i| {
            if(alphabet[i] == char) return i;          
        }
        return 30;
    }

    fn encode(self: cesar, key: i32, input: []const u8, allocator: std.mem.Allocator ) ![]u8 {

        var output = try allocator.alloc(u8, input.len); 
        for (input, 0..) |c, i| {
            const index = self.get_index(c); 
            const shifted = @mod(@as(i32, @intCast(index)) + key, 26);
            output[i] = self.alphabet[@intCast(shifted)];
        } 
        return output; 
    }

};

pub fn main(init: std.process.Init) !void {

    var stdout_buffer: [1024]u8 = undefined;    
    var stdout_writer = std.Io.File.stdout().writer(init.io, &stdout_buffer); 
    const stdout = &stdout_writer.interface;

    const allocator = init.gpa;
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const usable_args = args[1..];
    
    const output = out: {
        if (usable_args.len == 2 ) {
            const key = std.fmt.parseInt(i32, usable_args[1], 10) catch {
                break :out null;     
            };
            const input = usable_args[0];

            const Cesar = cesar.init();
            break :out try Cesar.encode(key, input, allocator);

        } else {
            break :out null;
        }

    } orelse {
        try stdout.print("Usage: cesar <string> < +|- key>\n", .{});
        try stdout.flush();
        return;
    }; 

    defer allocator.free(output); 
    try stdout.print("{s}\n", .{output}); 
    try stdout.flush();

}

