
# File: main.s
# Project: CPE 2300 - Etch / Paint
# Responsible: All Team Members
#
# Description:
# Main program that connects all project components.
# Initializes the drawing screen, processes user input,
# updates cursor position, and calls drawing functions.
#
# Main responsibilities:
# - Initialize program settings.
# - Run the main program loop.
# - Call functions from drawing.s, input.s, and tools.s.
# - Coordinate keyboard input and screen updates.
# - uses a,w,d,s to draw 

#INPUT 
.equ CLEAR,   0x2100100c
.equ PRESENT, 0x21001008
.equ DEV,     0x40000000
.equ KEYHIT,  0x2c
.equ WIDTH,   192
.equ HEIGHT,  144

.data
msg: .string "WASD: Draw | 1-7: Select color | E: Toggle eraser | C: Clear screen | l: Select starting value\n"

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
    
#DRAWING
draw_pixel:
li t0, 0x20000000       #Load framebuffer base address
li t1, 192
mul t2, a1, t1          # Multiply y by screen width
add t3, t2, a0          #offset ->why 0?
add t2, t3, t0          # offset to framebuffer base address
sb a4, 0(t2)            #Store color byte at address why imm not t3
ret                     #return to caller

#a0=x a1=y a2=ending-x a3=ending-y a4=color index
draw_line:
#
addi sp, sp, -32        # subtracting from sp makes more space bc stack
sw ra, 0(sp)            #sp is for stack addresses
sw a0, 4(sp)            # save 4 bytes after last save
sw a1, 8(sp)
sw a2, 12(sp)
sw a3, 16(sp)
sw a4, 20(sp)

# 2. Check if the line is horizontal or vertical
beq a1, a3, horizontal  # y1=y2
beq a0, a2, vertical    #x1=x2
j cleanup

horizontal:
blt a2, a0, reverseHorizontal
lw a0, 4(sp)
lw a1, 8(sp)
lw a4, 20(sp)

jal ra, draw_pixel
addi a0, a0, 1
sw a0, 4(sp)
lw a2, 12(sp)
bge a2, a0, horizontal
j cleanup


vertical:
blt a3, a1, reverseVertical
lw a0, 4(sp)
lw a1, 8(sp)
lw a4, 20(sp)

jal ra, draw_pixel
addi a1, a1, 1
sw a1, 8(sp)
lw a3, 16(sp)
bge a3, a1, vertical
j cleanup

reverseHorizontal:
lw a0, 4(sp)
lw a1, 8(sp)
lw a4, 20(sp)

jal ra, draw_pixel
addi a0, a0, -1
sw a0, 4(sp)
lw a2, 12(sp)
bge a0, a2, reverseHorizontal
j cleanup

reverseVertical:
lw a0, 4(sp)
lw a1, 8(sp)
lw a4, 20(sp)

jal ra, draw_pixel
addi a1, a1, -1
sw a1, 8(sp)
lw a3, 16(sp)
bge a1, a3, reverseVertical
j cleanup

cleanup: #so it knows where to go after the line finishes
lw ra, 0(sp)
addi sp, sp, 32
ret

# Colors and Drawing Tools
.equ TOOLS_FB,      0x20000000
.equ TOOLS_CLEAR,   0x2100100c
.equ TOOLS_PRESENT, 0x21001008
.equ TOOLS_WIDTH,   192
.equ TOOLS_HEIGHT,  144

.data
.align 2
cur_color:  .word 1      # white
erase_mode: .word 0      # 0 = draw, 1 = erase

.text
# a0 = color index
set_color:
    andi a0, a0, 0xFF
    la   t0, cur_color
    sw   a0, 0(t0)
    la   t0, erase_mode
    sw   zero, 0(t0)
    ret

clear_screen:
    li   t0, TOOLS_CLEAR
    sw   zero, 0(t0)
    li   t0, TOOLS_PRESENT
    sw   zero, 0(t0)
    ret

# a0 = x, a1 = y
erase_pixel:
    li   t0, TOOLS_WIDTH
    bgeu a0, t0, erase_done
    li   t1, TOOLS_HEIGHT
    bgeu a1, t1, erase_done

    mul  t1, a1, t0
    add  t1, t1, a0
    li   t0, TOOLS_FB
    add  t1, t1, t0       # FB + y * WIDTH + x
    sb   zero, 0(t1)
    li   t0, TOOLS_PRESENT
    sw   zero, 0(t0)
erase_done:
    ret

toggle_mode:
    la   t0, erase_mode
    lw   t1, 0(t0)
    xori t1, t1, 1        # switch between 0 and 1
    sw   t1, 0(t0)
    ret

# a0 = key; 1-7 colors, e eraser, c clear
handle_tool_key:
    li   t0, 'c'
    beq  a0, t0, clear_screen
    li   t0, 'e'
    beq  a0, t0, toggle_mode
    li   t0, '1'
    bltu a0, t0, tools_done
    li   t0, '7'
    bltu t0, a0, tools_done
    addi a0, a0, -48      # ASCII to number
    j    set_color

tools_done:
    ret
