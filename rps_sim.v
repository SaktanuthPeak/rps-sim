module D_FF (q, d, clk, reset);
    output q;
    input d, clk, reset;
    reg q;
    
    always @(posedge reset or negedge clk)
    if (reset)
        q = 1'b0;
    else
        q = d;
endmodule

module T_FF (q, clk, reset);
    output q;
    input clk, reset;
    wire d;
    D_FF dff0 (q, d, clk, reset);
    not n1 (d, q); 
endmodule

module ripple_carry_counter (q, clk, reset);
    output [3:0] q; 
    input clk, reset;
    
    T_FF tff0 (q[0], clk, reset);
    T_FF tff1 (q[1], q[0], reset);
    T_FF tff2 (q[2], q[1], reset);
    T_FF tff3 (q[3], q[2], reset);
endmodule

module rps_logic (
    input [1:0] p1_choice,
    input [1:0] p2_choice,
    output p1_win,
    output p2_win
);
    wire r1_beat_s2, p1_beat_r2, s1_beat_p2;
    wire r2_beat_s1, p2_beat_r1, s2_beat_p1;

    assign p1_win = (p1_choice == 2'b01 && p2_choice == 2'b11) || 
                    (p1_choice == 2'b10 && p2_choice == 2'b01) || 
                    (p1_choice == 2'b11 && p2_choice == 2'b10);

    assign p2_win = (p2_choice == 2'b01 && p1_choice == 2'b11) || 
                    (p2_choice == 2'b10 && p1_choice == 2'b01) || 
                    (p2_choice == 2'b11 && p1_choice == 2'b10);
endmodule

module bcd_to_7seg (
    input [3:0] bcd,
    output reg [6:0] seg // a,b,c,d,e,f,g
);
    always @(bcd)
    case (bcd)
        4'd0: seg = 7'b1111110; // เลข 0
        4'd1: seg = 7'b0110000; // เลข 1
        4'd2: seg = 7'b1101101; // เลข 2
        4'd3: seg = 7'b1111001; // เลข 3
        4'd4: seg = 7'b0110011; // เลข 4
        4'd5: seg = 7'b1011011; // เลข 5
        4'd6: seg = 7'b1011111; // เลข 6
        4'd7: seg = 7'b1110000; // เลข 7
        4'd8: seg = 7'b1111111; // เลข 8
        4'd9: seg = 7'b1111011; // เลข 9
        default: seg = 7'b0000000; // ดับหมด
    endcase
endmodule

module stimulus;
    reg clk_manual;
    reg reset;
    reg [1:0] p1_select, p2_select; 
    
    wire p1_is_winner, p2_is_winner;
    wire p1_score_clock, p2_score_clock;
    wire [3:0] score_p1, score_p2;
    wire [6:0] display_p1, display_p2;

    rps_logic referee (p1_select, p2_select, p1_is_winner, p2_is_winner);

    assign p1_score_clock = p1_is_winner & clk_manual;
    assign p2_score_clock = p2_is_winner & clk_manual;

    ripple_carry_counter counter_p1 (score_p1, p1_score_clock, reset);
    ripple_carry_counter counter_p2 (score_p2, p2_score_clock, reset);

    bcd_to_7seg disp1 (score_p1, display_p1);
    bcd_to_7seg disp2 (score_p2, display_p2);

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, stimulus);
    end

    initial begin
        // 1. เริ่มต้น Reset ระบบ
        reset = 1; clk_manual = 0; p1_select = 0; p2_select = 0;
        #10 reset = 0; // ปล่อย Reset

        // -----------------------------------------------------
        // รอบที่ 1: P1 ชนะ (ค้อน vs กรรไกร) -> P1=1
        // -----------------------------------------------------
        #10 p1_select = 2'b01; p2_select = 2'b11; 
        #10 clk_manual = 1; #10 clk_manual = 0; // กดปุ่มแล้วปล่อย

        // -----------------------------------------------------
        // รอบที่ 2: P1 ชนะ (กระดาษ vs ค้อน) -> P1=2
        // -----------------------------------------------------
        #10 p1_select = 2'b10; p2_select = 2'b01;
        #10 clk_manual = 1; #10 clk_manual = 0;

        // -----------------------------------------------------
        // รอบที่ 3: P1 ชนะ (กรรไกร vs กระดาษ) -> P1=3 (ครบตามเป้า)
        // -----------------------------------------------------
        #10 p1_select = 2'b11; p2_select = 2'b10;
        #10 clk_manual = 1; #10 clk_manual = 0;

        // -----------------------------------------------------
        // รอบที่ 4: P2 ชนะ (กรรไกร vs ค้อน) -> P2=1
        // -----------------------------------------------------
        #10 p1_select = 2'b11; p2_select = 2'b01; // หมายเหตุ: P2 ออกค้อน(01) ชนะ กรรไกร(11)
        #10 clk_manual = 1; #10 clk_manual = 0;

        // -----------------------------------------------------
        // รอบที่ 5: P2 ชนะ (ค้อน vs กระดาษ) -> P2=2
        // -----------------------------------------------------
        #10 p1_select = 2'b01; p2_select = 2'b10; // P2 กระดาษ(10) ชนะ ค้อน(01)
        #10 clk_manual = 1; #10 clk_manual = 0;

        // -----------------------------------------------------
        // รอบที่ 6: P2 ชนะ (กระดาษ vs กรรไกร) -> P2=3 (เสมอแล้ว!)
        // -----------------------------------------------------
        #10 p1_select = 2'b10; p2_select = 2'b11; // P2 กรรไกร(11) ชนะ กระดาษ(10)
        #10 clk_manual = 1; #10 clk_manual = 0;

        // -----------------------------------------------------
        // แถม: รอบที่ 7 (เสมอ - Tie) คะแนนต้องไม่เปลี่ยน
        // -----------------------------------------------------
        #10 p1_select = 2'b01; p2_select = 2'b01; // ค้อนชนค้อน
        #10 clk_manual = 1; #10 clk_manual = 0;

        #50 $finish; 
    end
    
    // แสดงผล
    initial begin
        $monitor("Time=%03d | P1เลือก=%b P2เลือก=%b | ใครชนะ(1/2)=%b/%b | คะแนน P1=%d  P2=%d", 
                $time, p1_select, p2_select, p1_is_winner, p2_is_winner, score_p1, score_p2);
    end

endmodule