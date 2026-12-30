# Music Track MP3 in Assembly (RISCV RARS 1.6)
# Require Keyboard and Display MMIO Simulator connected

# The system dialog will be "temporarily" displayed at Run I/O Segment
# I will try to display at the Display Simulator if there is still time

#-------Procedure to MIDI output----------------------------------------------------#
# System call: 33
# 		Pitch: 	a0 (0 - 127), octaves: +- 12
# 	 Duration: 	a1 (in millisecond, length of the tone)
#  Instrument: 	a2 (0 - 127, see more in syscalls)
# 	  Volumne: 	a3 (0 - 127, silent to loudest, default 100)
# A music track is represented as a string of parameters "a0,a1,a2,a3,a0,a1,..."
#-----------------------------------------------------------------------------------#

.eqv KEY_INPUT	0xFFFF0004	# Receiver Data register
.eqv KEY_READY	0xFFFF0000	# Receiver Control register

.eqv DISPLAY_OUT	0xFFFF000C	# Transmitter Data register
.eqv DISPLAY_READY	0xFFFF0008	# Transmitter Control Register

.data	# Storing tracks and properties
	Track_1:		.string "56,130,1,100,58,130,1,100,61,130,1,100,58,130,1,100,65,400,1,100,65,400,1,100,63,900,1,100,56,130,1,100,58,130,1,100,61,130,1,100,58,130,1,100,63,400,1,100,63,400,1,100,61,900,1,100,56,130,1,100,58,130,1,100,61,130,1,100,58,130,1,100,61,500,1,100,63,300,1,100,60,380,1,100,58,120,1,100,56,550,1,100,56,350,1,100,63,600,1,100,61,900,1,100"
	Track_2:		.string "67,300,42,100,74,600,42,100,67,300,42,100,74,600,42,100,67,300,42,100,67,300,42,100,66,300,42,100,67,300,42,100,69,1200,42,100,62,300,42,100,69,600,42,100,69,300,42,100,74,600,42,100,66,120,42,100,66,120,42,100,69,600,42,100,67,600,42,100,66,600,42,100,67,1200,42,100,71,600,42,100,64,800,42,100,64,300,42,100,62,600,42,100,69,300,42,100,69,1500,42,100,69,1500,42,100,71,300,42,100,72,300,42,100,71,2000,42,100"
	Track_3:		.string	"60,380,65,100,62,390,65,100,63,400,65,100,70,180,65,100,72,180,65,100,70,180,65,100,72,180,65,100,70,600,65,100,63,180,65,100,70,180,65,100,72,180,65,100,70,180,65,100,72,180,65,100,70,600,65,100,63,180,65,100,70,180,65,100,72,180,65,100,70,180,65,100,72,180,65,100,74,370,65,100,75,370,65,100,70,370,65,100,68,370,65,100,67,370,65,100,63,370,65,100,60,850,65,100,60,370,65,100,67,370,65,100,65,370,65,100,63,370,65,100,62,370,65,100,63,370,65,100,70,2000,65,100"
	Track_4:		.string	"62,500,10,100,69,500,10,100,62,500,10,100,64,500,10,100,57,500,10,100,69,250,10,100,70,250,10,100,69,500,10,100,67,500,10,100,65,500,10,100,60,1000,10,100,57,500,10,100,58,500,10,100,65,500,10,100,65,250,10,100,67,250,10,100,65,500,10,100,57,500,10,100,58,500,10,100,59,500,10,100,60,500,10,100,62,250,10,100,65,250,10,100,65,500,10,100,64,1000,10,100"
	Track_Size:		.word	4
	
.data	# System interface
	sys.help:	.asciz "Select a track by entering 1, 2, 3, 4 on the keyboard. Enter 0 to stop/resume the current track.\nPress 'Esc' to exit the program.\n"
	sys.error:	.asciz "Invalid input data or out of track range! Please enter number from 1 to 4 to select a track. Enter 0 to stop/resume the current track.\n"
	sys.error_play:		.asciz "There is no track currently playing to stop/resume.\n"
	sys.play_track:		.asciz "Now playing track "
	sys.play_track_end:	.asciz ".\n"
	sys.stop:			.asciz "Stop playing the current track.\n"
	sys.resume:			.asciz "Resume playing the current track.\n"
	sys.replay:			.asciz "Replaying the current track.\n"
	sys.exit:			.asciz "Exit the program."
	
	# Track condition: 0-stop, 1-resume
	
.text
# Constant registers: 	s9 (Esc), s10 (10), s11(',')
#						t3, t4, t5, t6 (Keyboard and Display)
#						s7 (track status: 0/1/2)
# 


Setup:
	# Save 4 tracks in stack
	addi sp, sp, -16

	la t0, Track_1
	sw t0, 0(sp)
	la t0, Track_2
	sw t0, 4(sp)
	la t0, Track_3
	sw t0, 8(sp)
	la t0, Track_4
	sw t0, 12(sp)
	
	# Setup external interruption (keyboard input)
	la t0, handler
	csrrs zero, utvec, t0
	
	li t0, 0x100
	csrrs zero, uie, t0
	
	csrrsi zero, ustatus, 1
	
	# Setup address for keyboard input
	li t3, KEY_INPUT
	li t4, KEY_READY
	li t5, DISPLAY_OUT
	li t6, DISPLAY_READY
	
	li t0, 0x02
	sw t0, 0(t4)
	
	# Setup value for later use (constant, DO NOT CHANGE)
	li s11, ','		# character to extract note information
	li s9, 27		# character to exit the program
	li s10, 10		# for later use
	
	# Reset some variable 
	li t1, 0	# Track address
	li s7, 0	# Track flag (0 = stop, 1 = play, 2 = switch, initial = 0)
	li s8, 0	# Key input (0 to 4, Esc to exit, other meaning error)
	
SystemStart:
	li a7, 4
	la a0, sys.help
	ecall
	
	
	
# Waiting for inital input / idle loop / stop state
Stalling_Setup:
	li s8, 0
Stalling:
	# TODO: Checking s8 in 2 states to change state
	bnez s8, Execute_Input
	j Stalling

#===========================================================================#
Start_Track:
	addi t1, t1, -1		# Current track's address
	mv t0, t1			# Copy of that track to play
	li s7, 1
	
	li a0, 0
	li a1, 0
	li a2, 0
	li a3, 0

#-------------------------Extract note procedure------------------------#
# To be fair I don't think of any better algorithm than just extract every 
# character of the string so let just keep it this way

# Important registers: t0, t1, s0, a0 -> a3, a7

Extract_Note:
	# Reset note
	li a0, 0
	li a1, 0
	li a2, 0
	li a3, 0
	
Extract_Pitch:		# parameter [a0]: pitch
	# Extract each character
	addi t0, t0, 1
	lbu s0, 0(t0)
	beq s0, s11, Extract_Duration	# If it is ',' then extract next information
	
	# Change to decimal number and x10 if it has not reach ',' yet
	addi s0, s0, -48
	mul a0, a0, s10
	add a0, a0, s0		# a = a * 10 + s0
	
	j Extract_Pitch
	
Extract_Duration:	# parameter [a1]: duration
	addi t0, t0, 1
	lbu s0, 0(t0)
	beq s0, s11, Extract_Instrument

	addi s0, s0, -48
	mul a1, a1, s10
	add a1, a1, s0

	j Extract_Duration

Extract_Instrument:	# parameter [a2]: instrument
	addi t0, t0, 1
	lbu s0, 0(t0)
	beq s0, s11, Extract_Volume
	
	addi s0, s0, -48
	mul a2, a2, s10
	add a2, a2, s0
	
	j Extract_Instrument
		
Extract_Volume:		# parameter [a3]: volume
	addi t0, t0, 1
	lbu s0, 0(t0)
	beq s0, s11, Play	# If reaches ',' then play
	beq s0, zero, Play	# If reaches end of track then play
	
	addi s0, s0, -48
	mul a3, a3, s10
	add a3, a3, s0	
	
	j Extract_Volume
		
Play:
	li a7, 31	# Play MIDI note
	ecall
	
	li a7, 32
	mv a0, a1
	ecall

	# if s7 != 1 then it switches to different state (stop/change track)
	li s6, 1
	bne s7, s6, Input_Interruption_Handling
	
	beq s0, zero, Wait	# If reaches end of track then wait to replay
	j Extract_Note		# else continue playing track
	
# Procedure to replay after finishish the current track
Wait:
	li a7, 32
	li a0, 3000		# Sleep 3s before playing again
	ecall
	
	li a7, 4
	la a0, sys.replay
	ecall
	
	mv t0, t1		# Copy the track's address again to replay
	
	# if s7 != 1 then it switches to different state (stop/change track)
	li s6, 1
	bne s7, s6, Input_Interruption_Handling

	j Extract_Note

Input_Interruption_Handling:
	j Execute_Input


#===========================================================================#



#========Exit the program when press 'Esc'=======#
Exit:
	addi sp, sp, 52		# Restore stack address

	li a7, 4
	la a0, sys.exit
	ecall
	
	li a7, 10
	ecall
#================================================#	



#============================Execute Input===================================#
Execute_Input:
	li s6, 2
	beq s7, s6, Detect_Track_Success_Execute	# s7 in state 2
	
Detect_Error_Replay_Execute:
	beqz t1, Stalling_Setup

Detect_Stop_Execute:	# When enter 0
	bnez s7, Detect_Resume_Execute	# -> s7 in state 1
	j Stalling_Setup

Detect_Resume_Execute:	# When enter 0 again or detect track failed
	jr ra	# jump to next instruction in EXTRACT_NOTE
							
Detect_Track_Success_Execute:
	# Select track to play
	addi s8, s8, -48
	addi s8, s8, -1
	slli s8, s8, 2
	add s8, sp, s8		# s8 = sp address of track address (+ offset)
	
	lw t1, 0(s8)		# take track address
	j Start_Track
#============================================================================#



#=========================Interrupt Service Routine==========================#
# Handle and detect key input
# After that use uret to return back to stalling mode or playing note loop
#============================================================================#
handler:
	lw s8, 0(t3)
	
	# Save data of Extract_Node procedure
	addi sp, sp, -36
	sw t0, 0(sp)
	sw t1, 4(sp)
	sw s0, 8(sp)
	sw a0, 12(sp)
	sw a1, 16(sp)
	sw a2, 20(sp)
	sw a3, 24(sp)
	sw a7, 28(sp)
	sw s8, 32(sp)
	
Detect_Input:
	# If press "Esc" then exit right away (pls don't judge me doing this in handler)
	beq s8, s9, Exit
	
	addi s8, s8, -48	# change to number
	
# CASE 1: STOP/RESUME WHEN THERE IS NO TRACK CURRENTLY PLAYING
Detect_Error_Replay:	
	bnez s8, Detect_Track_Success	# If not '0' meaning "playing" track 
	bnez t1, Stop_Resume			# else it is currently playing/stopping 
	# t1 is currently holding the address of track
	# so if it = 0 then the program has not started
	
	# Else error in stop/resume while the program has not played any track
	li a7, 4
	la a0, sys.error_play
	ecall
	
	j return			# Jump back to stalling 
	
	
# CASE 3: PLAY TRACK (NO ERROR)
Detect_Track_Success:
	la t0, Track_Size
	lw t0, 0(t0)	# Load track size
	
	# Error input (out of range or invalid character)
	bgt s8, t0, Detect_Track_Error
	bltz s8, Detect_Track_Error

	# Interface printing current track
	li a7, 4
	la a0, sys.play_track
	ecall
	
	li a7, 1
	mv a0, s8
	ecall
	
	li a7, 4
	la a0, sys.play_track_end
	ecall
	
	li s7, 2	# Flag 2 = switch track
	
	j return


# CASE 2: INPUT TRACK BUT OUT OF SIZE OR INVALID INPUT
Detect_Track_Error:
	li a7, 4
	la a0, sys.error
	ecall
	
	li s7, 1	# Flag 1 = still playing current track
	
	j return
	
# CASE 4: STOP/RESUME TRACK (NO ERROR)
Stop_Resume:
	beqz s7, Resume	# s7 = 0 -> currently stop -> resume 
	# Else s7 = 1 -> currently play -> stop
Stop:
	li a7, 4
	la a0, sys.stop
	ecall
	
	# Save next note in ra for resume 
	la ra, Extract_Note
	
	li s7, 0	# state = stop
	j return

Resume:
	li a7, 4
	la a0, sys.resume
	ecall
	
	li s7, 1	# state = resume
	j return

return:
	# Restore data of Extract_Node procedure
	lw t0, 0(sp)
	lw t1, 4(sp)
	lw s0, 8(sp)
	lw a0, 12(sp)
	lw a1, 16(sp)
	lw a2, 20(sp)
	lw a3, 24(sp)
	lw a7, 28(sp)
	lw s8, 32(sp)
	addi sp, sp, 36

	uret




