// https://pokeapi.co/api/v2/pokemon/{name}

const std = @import("std");

const PokemonApiResponse = struct {
    id: u32,
    name: []u8,
    height: u16,      // decimeters
    weight: u16,      // hectograms
    types: []struct {
        slot: u8,
        type: struct { name: []u8 },
    },
    stats: []struct {
        base_stat: u16,
        stat: struct { name: []u8 },
    },
    abilities: []struct {
        ability: struct { name: []u8 },
        is_hidden: bool,
        slot: u8,
    },
    sprites: struct {
        front_default: ?[]u8, 
    },
};

const PokemonApiError = error {
    RequestError,
    ParseError,
    CommandError
};

fn get_pokemon_image(io: std.Io, gpa: std.mem.Allocator, sprite_url: ?[]u8) ![]u8{
    const sprite_to_curl = sprite_url orelse "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/female/25.png"; // default image
                                                                                                                                       //
    const sprite_temp_route = "/tmp/pokeImg.png";
    const wget_sprite = try std.process.run(gpa, io, .{
        .argv = &.{"wget","-qcO", sprite_temp_route , sprite_to_curl},
        // wget -qcO [PATH] http://example.com/file.zip
        .expand_arg0 = .expand,
    });
    defer gpa.free(wget_sprite.stdout);
    defer gpa.free(wget_sprite.stderr);
    
    switch (wget_sprite.term) {
        .exited => |code| {
            if(code != 0) { 
                return error.DownloadFailed; 
            }   
        }, 
        else => return error.DownloadCrashed,
    }

    const chafa_sprite_result = try std.process.run(gpa, io, .{
        .argv = &.{"chafa", sprite_temp_route},
        .expand_arg0 = .expand,
    });
    defer gpa.free(chafa_sprite_result.stderr);

    switch (chafa_sprite_result.term) {
        .exited => |code| {
            if(code != 0) { 
                return error.ChafaFailed; 
            }   
        }, 
        else => return error.ChafaCrashed,

    }
    const rm_tmp_sprite = try std.process.run(gpa, io, .{
        .argv = &.{"rm", sprite_temp_route},
        .expand_arg0 = .expand,
    });
    defer gpa.free(rm_tmp_sprite.stderr);
    defer gpa.free(rm_tmp_sprite.stdout);

    return chafa_sprite_result.stdout;
}

fn get_pokemon_info(io: std.Io, gpa: std.mem.Allocator, name: []const u8) ![]u8{
    var client: std.http.Client = .{
        .allocator = gpa,
        .io = io
    };
    defer client.deinit();

    var response_body = std.Io.Writer.Allocating.init(gpa);
    defer response_body.deinit();
    
    const url = try std.fmt.allocPrint(
        gpa, 
        "https://pokeapi.co/api/v2/pokemon/{s}", 
        .{name}
    );
    defer gpa.free(url); 

    const response = client.fetch(.{
        .location = .{ .url = url},
        .response_writer = &response_body.writer,
    }) catch {
        return PokemonApiError.RequestError;
    };

    if (response.status.class() == .success) {
        const raw_response: []u8 = response_body.written();

        const parsed_quote = try std.json.parseFromSlice(
            PokemonApiResponse,
            gpa,
            raw_response,
            .{
                .ignore_unknown_fields = true,
            }
        );
        defer parsed_quote.deinit();

        const pokemon = parsed_quote.value; 
        const pokemon_sprite = get_pokemon_image(io, gpa, pokemon.sprites.front_default) catch {
            return PokemonApiError.CommandError; 
        };

        defer gpa.free(pokemon_sprite); 

        const final_spec_sheet = std.fmt.allocPrint(
            gpa,
            "{s} Name: {s} Id: {d}\n Height: {d} Weight: {d}\n",
            .{
                pokemon_sprite, 
                pokemon.name, pokemon.id, 
                pokemon.height, pokemon.weight,
            }
        );

        return final_spec_sheet;

    } else {
        return PokemonApiError.RequestError;
    }
    
}

pub fn main(init: std.process.Init) !void {

    // stdout
    var stdout_buffer: [1024]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writer(init.io, &stdout_buffer); 
    const stdout = &stdout_writer.interface;
    // stdout
    const io = init.io; 
    const gpa = init.gpa;

    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const usable_args = args[1..];

    if (usable_args.len > 1) {
        try stdout.print("Usage: pokemon <name>\n", .{});
        try stdout.flush();
        return;
    }

    const pokemon = get_pokemon_info(io, gpa, usable_args[0]) catch |err| {
        const msg = switch (err) {
            PokemonApiError.RequestError => "Request error check your internet connection",
            PokemonApiError.CommandError => "There was an error to solve try installing these commands: chafa, wget, rm", 
            else => "Sorry there was an error" 
        };
        try stdout.print("{s}\n", .{msg});
        try stdout.flush();
        return;
    };

    defer gpa.free(pokemon);

    try stdout.print("{s}", .{pokemon});
    try stdout.flush();
}

