// https://uselessfacts.jsph.pl/api/v2/facts/random
// {
//   "id": "8b74b2fc295ef251b04b59758039f0eb",
//   "text": "Babies are born without kneecaps. They don`t appear until the child reaches 2-6 years of age.",
//   "source": "djtech.net",
//   "source_url": "http://www.djtech.net/humor/useless_facts.htm",
//   "language": "en",
//   "permalink": "https://uselessfacts.jsph.pl/api/v2/facts/8b74b2fc295ef251b04b59758039f0eb"
// }

const std = @import("std");
const Client = std.http.Client; 

// const FactsError = error {
//     ParseError,
//     RequestError
// };

const ApiFact = struct {
    text: []u8,
};

fn get_fact_from_api(io: std.Io, gpa: std.mem.Allocator) ![]u8 {

    var http_client: Client = .{
        .allocator = gpa,
        .io = io,
    };
    defer http_client.deinit();

    var response_body = std.Io.Writer.Allocating.init(gpa);
    defer response_body.deinit();

    const response = try http_client.fetch(
        .{
            .location = .{ .url = "https://uselessfacts.jsph.pl/api/v2/facts/random" },
            .response_writer = &response_body.writer,
        }
    );

    if (response.status.class() == .success) { 

        const raw_response: []u8 = response_body.written();
        const parsed_response = try std.json.parseFromSlice(
            ApiFact, 
            gpa, 
            raw_response, 
            .{.ignore_unknown_fields = true}
        );

        defer parsed_response.deinit();


        if (parsed_response.value.text.len == 0) return error.ParseError; 

        const fact: []u8 = try std.fmt.allocPrint(
            gpa, 
            "{s}", 
            .{parsed_response.value.text}
        );

        return fact;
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

    const fact: []u8 = get_fact_from_api(io, gpa) catch {
        const msg = "The name \"Wi-Fi\" doesn't actually stand for \"Wireless Fidelity\" or mean anything at all";

        try stdout.print("{s}\n", .{msg});
        try stdout.flush();
        return;
    };

    defer gpa.free(fact); 

    const dashes: []u8 = try gpa.alloc(u8, fact.len);
    defer gpa.free(dashes); 
    @memset(dashes, '-');

    try stdout.print("{s}\n{s}\n{s}\n", .{dashes, fact, dashes});
    try stdout.flush(); 
} 
