const std = @import("std");

// https://zenquotes.io/api/random

// [{"q":"Anyone who wants to achieve a dream must stay strong, focused and steady.","a":"Estee Lauder","h":"<blockquote>&ldquo;An
// yone who wants to achieve a dream must stay strong, focused and steady.&rdquo; &mdash; <footer>Estee Lauder<\/footer><\/blockqu
// ote>"}]%                                                                                                                       

const ApiQuote = struct {
    q: []const u8,
    a: []const u8,
};

fn get_quote_from_api(io: std.Io, gpa: std.mem.Allocator ) ![]u8 { 

    var http_client: std.http.Client = .{
        .allocator = gpa,
        .io = io
    };
    defer http_client.deinit();

    var response_body = std.Io.Writer.Allocating.init(gpa);
    defer response_body.deinit();

    const response = try http_client.fetch(.{
        .location = .{ .url = "https://zenquotes.io/api/random" },
        .response_writer = &response_body.writer,
    });

    if (response.status.class() == .success) {

        const raw_response: []u8 = response_body.written(); 
        const parsed_quote = try std.json.parseFromSlice(
            []ApiQuote,
            gpa,
            raw_response,
            .{.ignore_unknown_fields = true}
        ); 
        defer parsed_quote.deinit();

        if(parsed_quote.value.len == 0) return error.ParseError;

        const finalQuote = try std.fmt.allocPrint(
            gpa, 
            "{s} -{s}", 
            .{parsed_quote.value[0].q, parsed_quote.value[0].a}
        ); 

        return finalQuote;

    } else {
        return error.RequestError; 
    } 
}

// fn quote_data_base() !void {
//
//
// } TODO

pub fn main(init: std.process.Init) !void {
    // stdout
    var stdout_buffer: [1024]u8 = undefined; 
    var stdout_writer = std.Io.File.stdout().writer(init.io, &stdout_buffer); 
    const stdout = &stdout_writer.interface;
    // stdout

    const gpa = init.gpa;
    const io = init.io;

    const quote = get_quote_from_api(io, gpa) catch {
        const msg = "We are all now connected by the Internet, like neurons in a giant brain";
        try stdout.print("{s}\n", .{msg});
        try stdout.flush();
        return;
    };

    defer gpa.free(quote);

    const dashes = try gpa.alloc(u8, quote.len); 
    defer gpa.free(dashes); 
    @memset(dashes, '-'); 

    try stdout.print("{s}\n{s}\n{s}\n", .{dashes, quote, dashes}); 
    try stdout.flush();
}
