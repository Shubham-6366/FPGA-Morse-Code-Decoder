
`timescale 1ns / 1ps

module Morsecode_letter(
    input  wire       clk, // 100 MHz clock
    input  wire       rst, // SW0 reset
    input  wire       btnC, // Center push button
    output reg  [6:0] seg, // Active-low cathodes
    output reg  [3:0] an, // Active-low anodes
    output wire [6:0] led
);

    // Timing parameters for 100 MHz clock
    parameter integer DEBOUNCE_LIMIT = 2_000_000; // 20 ms
    parameter integer DASH_LIMIT     = 25_000_000; // 250 ms dot/dash threshold
    parameter integer GAP_LIMIT      = 60_000_000; // 600 ms letter gap
    parameter integer REFRESH_LIMIT  = 100_000; // 1 ms per digit

    // Button synchronization and debounce
    reg btn_sync_0, btn_sync_1;
    reg btn_clean;
    reg [20:0] db_cnt;

    always @(posedge clk) begin
        if (rst) begin
            btn_sync_0 <= 1'b0;
            btn_sync_1 <= 1'b0;
            btn_clean  <= 1'b0;
            db_cnt     <= 21'd0;
        end else begin
            btn_sync_0 <= btnC;
            btn_sync_1 <= btn_sync_0;

            if (btn_sync_1 == btn_clean) begin
                db_cnt <= 21'd0;
            end else begin
                db_cnt <= db_cnt + 21'd1;
                if (db_cnt >= DEBOUNCE_LIMIT - 1) begin
                    btn_clean <= btn_sync_1;
                    db_cnt    <= 21'd0;
                end
            end
        end
    end

    // Button release detection
    reg btn_prev;

    always @(posedge clk) begin
        if (rst) btn_prev <= 1'b0;
        else     btn_prev <= btn_clean;
    end

    wire btn_released = !btn_clean && btn_prev;

    // Dot/dash timing and letter gap detection
    reg [27:0] press_cnt;
    reg [27:0] gap_cnt;
    reg [3:0]  pattern; // 0 = dot, 1 = dash
    reg [2:0]  sym_cnt;
    reg        letter_done;

    always @(posedge clk) begin
        if (rst) begin
            press_cnt   <= 28'd0;
            gap_cnt     <= 28'd0;
            pattern     <= 4'b0000;
            sym_cnt     <= 3'd0;
            letter_done <= 1'b0;
        end else begin
            letter_done <= 1'b0;

            if (btn_clean) begin
                gap_cnt <= 28'd0;
                if (press_cnt < 28'hFFFFFFF)
                    press_cnt <= press_cnt + 28'd1;

            end else if (btn_released) begin
                // Classify press as dot (0) or dash (1)
                if (sym_cnt < 3'd4) begin
                    pattern <= {pattern[2:0], (press_cnt >= DASH_LIMIT)};
                    sym_cnt <= sym_cnt + 3'd1;
                end
                press_cnt <= 28'd0;
                gap_cnt   <= 28'd0;

            end else if (sym_cnt > 3'd0) begin
                if (gap_cnt >= GAP_LIMIT - 1) begin
                    letter_done <= 1'b1;
                    gap_cnt     <= 28'd0;
                end else begin
                    gap_cnt <= gap_cnt + 28'd1;
                end
            end

            if (letter_done) begin
                pattern <= 4'b0000;
                sym_cnt <= 3'd0;
            end
        end
    end

    // Status LEDs
    assign led[0]   = btn_clean;
    assign led[1]   = btn_clean && (press_cnt >= DASH_LIMIT);
    assign led[5:2] = pattern;
    assign led[6]   = (sym_cnt > 3'd0) && !btn_clean;

    // Morse lookup table (A-Z)
    // 0 = blank, 1-26 = A-Z, 27 = invalid
    reg [4:0] decoded_char;

    always @(*) begin
        case ({sym_cnt, pattern})

            {3'd1, 4'b0000}: decoded_char = 5'd5;  // E (.)
            {3'd1, 4'b0001}: decoded_char = 5'd20; // T (-)

            {3'd2, 4'b0000}: decoded_char = 5'd9;  // I (..)
            {3'd2, 4'b0001}: decoded_char = 5'd1;  // A (.-)
            {3'd2, 4'b0010}: decoded_char = 5'd14; // N (-.)
            {3'd2, 4'b0011}: decoded_char = 5'd13; // M (--)

            {3'd3, 4'b0000}: decoded_char = 5'd19; // S (...)
            {3'd3, 4'b0001}: decoded_char = 5'd21; // U (..-)
            {3'd3, 4'b0010}: decoded_char = 5'd18; // R (.-.)
            {3'd3, 4'b0011}: decoded_char = 5'd23; // W (.--)
            {3'd3, 4'b0100}: decoded_char = 5'd4;  // D (-..)
            {3'd3, 4'b0101}: decoded_char = 5'd11; // K (-.-)
            {3'd3, 4'b0110}: decoded_char = 5'd7;  // G (--.)
            {3'd3, 4'b0111}: decoded_char = 5'd15; // O (---)

            {3'd4, 4'b0000}: decoded_char = 5'd8;  // H (....)
            {3'd4, 4'b0001}: decoded_char = 5'd22; // V (...-)
            {3'd4, 4'b0010}: decoded_char = 5'd6;  // F (..-.)
            {3'd4, 4'b0100}: decoded_char = 5'd12; // L (.-..)
            {3'd4, 4'b0110}: decoded_char = 5'd16; // P (.--.)
            {3'd4, 4'b0111}: decoded_char = 5'd10; // J (.---)
            {3'd4, 4'b1000}: decoded_char = 5'd2;  // B (-...)
            {3'd4, 4'b1001}: decoded_char = 5'd24; // X (-..-)
            {3'd4, 4'b1010}: decoded_char = 5'd3;  // C (-.-.)
            {3'd4, 4'b1011}: decoded_char = 5'd25; // Y (-.--)
            {3'd4, 4'b1100}: decoded_char = 5'd26; // Z (--..)
            {3'd4, 4'b1101}: decoded_char = 5'd17; // Q (--.-)

            default: decoded_char = 5'd27; // Invalid sequence

        endcase
    end

    // Four-character display buffer
    reg [4:0] char_buf [3:0]; // [3] leftmost, [0] rightmost

    always @(posedge clk) begin
        if (rst) begin
            char_buf[3] <= 5'd0;
            char_buf[2] <= 5'd0;
            char_buf[1] <= 5'd0;
            char_buf[0] <= 5'd0;
        end else if (letter_done) begin
            char_buf[3] <= char_buf[2];
            char_buf[2] <= char_buf[1];
            char_buf[1] <= char_buf[0];
            char_buf[0] <= decoded_char;
        end
    end

    // Seven-segment display multiplexing
    reg [16:0] refresh_cnt;
    reg [1:0]  digit_sel;
    reg [4:0]  active_char;

    // Scan one digit every 1 ms
    always @(posedge clk) begin
        if (rst) begin
            refresh_cnt <= 17'd0;
            digit_sel   <= 2'd0;
        end else if (refresh_cnt >= REFRESH_LIMIT - 1) begin
            refresh_cnt <= 17'd0;
            digit_sel   <= digit_sel + 2'd1;
        end else begin
            refresh_cnt <= refresh_cnt + 17'd1;
        end
    end

    always @(*) begin
        case (digit_sel)
            2'd0: begin an = 4'b1110; active_char = char_buf[0]; end
            2'd1: begin an = 4'b1101; active_char = char_buf[1]; end
            2'd2: begin an = 4'b1011; active_char = char_buf[2]; end
            2'd3: begin an = 4'b0111; active_char = char_buf[3]; end
        endcase
    end

    // Active-low segment patterns {CG, CF, CE, CD, CC, CB, CA}
    always @(*) begin
        case (active_char)
            5'd0:  seg = 7'b1111111; // Blank
            5'd1:  seg = 7'b0001000; // A
            5'd2:  seg = 7'b0000011; // b
            5'd3:  seg = 7'b1000110; // C
            5'd4:  seg = 7'b0100001; // d
            5'd5:  seg = 7'b0000110; // E
            5'd6:  seg = 7'b0001110; // F
            5'd7:  seg = 7'b1000010; // G
            5'd8:  seg = 7'b0001001; // H
            5'd9:  seg = 7'b1111001; // I
            5'd10: seg = 7'b1100001; // J
            5'd11: seg = 7'b0001010; // K
            5'd12: seg = 7'b1000111; // L
            5'd13: seg = 7'b1001000; // M
            5'd14: seg = 7'b0101011; // n
            5'd15: seg = 7'b1000000; // O
            5'd16: seg = 7'b0001100; // P
            5'd17: seg = 7'b0011000; // q
            5'd18: seg = 7'b0101111; // r
            5'd19: seg = 7'b0010010; // S
            5'd20: seg = 7'b0000111; // t
            5'd21: seg = 7'b1000001; // U
            5'd22: seg = 7'b1100011; // v
            5'd23: seg = 7'b1010101; // W
            5'd24: seg = 7'b0001001; // X
            5'd25: seg = 7'b0010001; // y
            5'd26: seg = 7'b0100100; // Z
            default: seg = 7'b0101100; // '?'
        endcase
    end

endmodule
