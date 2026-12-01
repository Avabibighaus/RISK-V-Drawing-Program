.equ CLEAR,   0x2100100c
.equ PRESENT, 0x21001008
.equ DEV,     0x40000000
.equ LED,     0x00
.equ SW,      0x04
.equ KEYHIT,  0x2c
.equ WIDTH,   192
.equ HEIGHT,  144

.data
msg: .string "WASD: Draw | 1-7: Select color | E: Toggle eraser | C: Clear screen\n"

.align 2
line_mode:   .word 0
line_start_x:.word 0
line_start_y:.word 0

.text
main:
    # Print instructions
    la   a0, msg
    li   a7, 4
    ecall

    li   s0, DEV
    li   s1, 96          # cursor x
    li   s2, 72          # cursor y

    # Clear the screen once at startup
    jal ra, clear_screen

loop:
    # Mirror switches to LEDs
    lw   t0, SW(s0)
    sw   t0, LED(s0)

    # Read a key; 0 means no key is waiting
    lw   t0, KEYHIT(s0)
    beqz t0, loop

    li   t1, 'w'
    beq  t0, t1, move_up
    li   t1, 's'
    beq  t0, t1, move_down
    li   t1, 'a'
    beq  t0, t1, move_left
    li   t1, 'd'
    beq  t0, t1, move_right
    li   t1, 'l'
    beq  t0, t1, handle_line
    mv   a0, t0
    jal ra,  handle_tool_key
    j loop
   

move_up:
    beqz s2, loop
    addi s2, s2, -1
    j    draw_cursor

move_down:
    li   t1, HEIGHT-1
    bgeu s2, t1, loop
    addi s2, s2, 1
    j    draw_cursor

move_left:
    beqz s1, loop
    addi s1, s1, -1
    j    draw_cursor

move_right:
    li   t1, WIDTH-1
    bgeu s1, t1, loop
    addi s1, s1, 1
    j    draw_cursor

draw_cursor:
    la   t0, line_mode
    lw   t1, 0(t0)
    bnez t1, loop
    mv   a0, s1           # Put x into the register draw_pixel expects
    mv   a1, s2           # Put y into the register draw_pixel expects
    la   t0,  erase_mode   #connecting to erase mode
    lw   t1,  0(t0)        # loads vlaue 
    bnez t1, erase_cursor
    la   t0, cur_color    # allows user to pick color
    lw   a4, 0(t0)        # loads value at address
    jal  ra, draw_pixel   # Call your existing drawing function

    li   t3, PRESENT
    sw   t3, 0(t3)
    j    loop

    erase_cursor:
    jal ra, erase_pixel
    j loop 

handle_line:
    la   t0, line_mode
    lw   t1, 0(t0)
    beqz t1, save_line_start
    j    finish_line

save_line_start:
    la   t0, line_start_x
    sw   s1, 0(t0)

    la   t0, line_start_y
    sw   s2, 0(t0)

    la   t0, line_mode
    li   t1, 1
    sw   t1, 0(t0)
    j    loop

finish_line:
    la   t0, line_start_x
    lw   a0, 0(t0)

    la   t0, line_start_y
    lw   a1, 0(t0)

    mv   a2, s1
    mv   a3, s2

    la   t0, cur_color
    lw   a4, 0(t0)

    jal  ra, draw_line

    li   t3, PRESENT
    sw   zero, 0(t3)

    la   t0, line_mode
    sw   zero, 0(t0)
    j    loop