const std = @import("std");

const Base64 = struct {
    _table: *const [64]u8,

    pub fn init() Base64 { 
        const upper = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";   
        const lower = "abcdefghijklmnopqrstuvwxyz";
        const numbers_symbols = "0123456789+/";

        return Base64 {
            ._table = upper ++ lower ++ numbers_symbols
        };
    }

    pub fn char_at(self: Base64, index: usize) u8 {
        return self._table[index];
    } 

    pub fn char_index(self: Base64, char: usize) u8 {
       if (char == '=') {
           return 64;

       }
       var i: u8 = 0;
       var output_index: u8 = 0; 

       while (i < 64): (i += 1) {
           if (char == self.char_at(i)) {
               break;
           } 
           output_index += 1;
       }
       return output_index; 
    } 
    
    pub fn encode(self: Base64, input: []const u8, allocator: std.mem.Allocator) ![]u8 {

        if(input.len == 0) {
            return "";
        } 
        
        const n_out = try calc_encode_len(input);
        var out = try allocator.alloc(u8, n_out);
        var buf = [3]u8{0, 0, 0}; 
        var count: u8 = 0;
        var i_out: u64 = 0;  

        for(input, 0..) | _, i| {

            buf[count] = input[i]; 
            count += 1;

            if(count == 3) { 
                const first = buf[0]; 
                const second = buf[1];
                const third = buf[2]; 

                out[i_out] = self.char_at(first >> 2);  
                out[i_out + 1] = self.char_at(((first & 0x03) << 4) + (second >> 4)); 
                out[i_out + 2] = self.char_at(((second & 0x0f) << 2) + (third >> 6)); 
                out[i_out + 3] = self.char_at(third & 0x3f); 

                i_out += 4; 
                count = 0;
            }
        } 

        if (count == 1) {
            out[i_out] = self.char_at(buf[0] >> 2);
            out[i_out + 1] = self.char_at( (buf[0] & 0x03) << 4 );
            out[i_out + 2] = '=';
            out[i_out + 3] = '='; 
        }

        if (count == 2) {
            out[i_out] = self.char_at(buf[0] >> 2);
            out[i_out + 1] = self.char_at(((buf[0] & 0x03) << 4) + (buf[1] >> 4));
            out[i_out + 2] = self.char_at((buf[1] & 0x0f) << 2 );
            out[i_out + 3] = '=';
        }    

        return out;
    
    }
    pub fn decode(self: Base64, input: []const u8, allocator: std.mem.Allocator) ![]u8 {

        if(input.len == 0) {
            return "";
        } 
        
        const n_out = try calc_encode_len(input);
        var out = try allocator.alloc(u8, n_out);
        var buf = [4]u8{0, 0, 0, 0}; 
        var count: u8 = 0;
        var i_out: u64 = 0;  

        for(0..input.len) |i| {
            
            buf[count] = self.char_index(input[i]); 
            count += 1;
            if (count == 4) {

                out[i_out] = (buf[0] << 2) + (buf[1] >> 4);    

                if (buf[2] != 64 ) { 
                    out[i_out + 1] = (buf[1] << 4) + (buf[2] >> 2);
                }

                if (buf[3] != 64 ) { 
                    out[i_out + 2] = (buf[2] << 6) + (buf[3]);    
                }

                i_out += 3;
                count = 0;
            }
        }
        return out;
    }
};

pub fn calc_encode_len(input: []const u8) !usize {

    if(input.len < 3) return 4;

    const n_groups: usize = try std.math.divCeil(usize, input.len, 3);
    return n_groups * 4;
}

pub fn calc_decode_len(input: []const u8) !usize {

    if(input.len < 4) return 3;

    const n_groups: usize = try std.math.divFloor(usize, input.len, 4);
    const multiply_groups: usize = n_groups * 3;
    var i: usize = input.len - 1;

    while ( i > 0 ):( i -= 1 ) {

        if( input[i] == '=' ) {
            multiply_groups -= 1;

        } else break;
    }
    return multiply_groups;
}

pub fn main(init: std.process.Init) !void {

    var stdout_buffer: [1024]u8 = undefined; 
    var stdout_writer = std.Io.File.stdout().writer(init.io, &stdout_buffer);
    const stdout = &stdout_writer.interface;
    
    const args = try init.minimal.args.toSlice(init.arena.allocator()); 
    const usable_args = args[1..]; 
    const allocator = init.gpa;

    if (usable_args.len == 2 and (std.mem.eql(u8, usable_args[0], "encode") or std.mem.eql(u8, usable_args[0], "decode"))) { 

        const base64 = Base64.init(); 
        const output = e_d_output: { 
            if(std.mem.eql(u8, usable_args[0], "decode")){
              break :e_d_output try base64.decode(usable_args[1], allocator);

            } else {
                break :e_d_output try base64.encode(usable_args[1], allocator);
            }
        };
        defer allocator.free(output);
        try stdout.print("{s}\n", .{output}); 

    } else {
        try stdout.print("Usage: base64 decode|encode <string>\n", .{});
        try stdout.flush(); 
        return;

    }
    try stdout.flush(); 
}



