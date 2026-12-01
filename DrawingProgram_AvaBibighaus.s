
# File: drawing.s
#keyboard input or mouse 
# Project: CPE 2300 - Etch / Paint
# Responsible: Ava Bibighaus
#
# Description:
# Handles drawing pixels and lines on the screen.
# Calculates pixel memory addresses using x/y coordinates
# and writes color values to the framebuffer.
#
# Functions to implement:
# - draw_pixel: Draw a pixel at a given location.
# - draw_line: Draw a line between two points.
#
#a0=x-coordinates a1=y-coordiates a4=color index
#t0=frame buffer address t1=screen width
#adress=0x20000000+(y x pixle width)+ x
#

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
