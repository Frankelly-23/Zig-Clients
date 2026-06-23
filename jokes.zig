// https://official-joke-api.appspot.com/random_joke
// {
//   "type": "general",
//   "setup": "A termite walks into a bar and says...",
//   "punchline": "'Where is the bar tended?'",
//   "id": 21
// }

const std = @import("std");
const Client = std.http.Client; 

const ApiQuote = struct {
    setup: []u8,
    punchline: []u8,
};

fn get_joke_from_api(io: std.Io, gpa: std.mem.Allocator) ![]u8 {

    var http_client: Client = .{
        .allocator = gpa,
        .io = io,
    };
    defer http_client.deinit();

    var response_body = std.Io.Writer.Allocating.init(gpa);
    defer response_body.deinit();

    const response = try http_client.fetch(
        .{
            .location = .{ .url = "https://official-joke-api.appspot.com/random_joke" },
            .response_writer = &response_body.writer,
        }
    );

    if (response.status.class() == .success) { 

        const raw_response: []u8 = response_body.written();
        const parsed_response = try std.json.parseFromSlice(
            ApiQuote, 
            gpa, 
            raw_response, 
            .{.ignore_unknown_fields = true}
        );

        defer parsed_response.deinit();


        const joke_length = parsed_response.value.setup.len + parsed_response.value.punchline.len; 
        if (joke_length == 0) return error.ParseError; 

        const joke: []u8 = try std.fmt.allocPrint(
            gpa, 
            "{s} {s}", 
            .{parsed_response.value.setup, parsed_response.value.punchline}
        );
        return joke;
    } else {
        return error.RequestError;
    } 

}
pub fn main(init: std.process.Init) !void {

    // stdout
    var stdout_buffer: [1023]u8 = undefined; 
    var stdout_writer = std.Io.File.stdout().writer(init.io, &stdout_buffer); 
    const stdout = &stdout_writer.interface; 
    // stdout

    const io = init.io; 
    const gpa = init.gpa;

    const joke: []u8 = get_joke_from_api(io, gpa) catch {
        const msg = "My WiFi and I are in a toxic relationship. It says we're \"connected,\" but it's emotionally unavailable when I need it most.";

        try stdout.print("{s}\n", .{msg});
        try stdout.flush();
        return;
    };

    defer gpa.free(joke); 

    const dashes: []u8 = try gpa.alloc(u8, joke.len);
    defer gpa.free(dashes); 
    @memset(dashes, '-');

    try stdout.print("{s}\n{s}\n{s}\n", .{dashes, joke, dashes});
    try stdout.flush(); 
} 
