--!strict
const JVM = require(script["Java Virtual Machine"])
const JVMDebug = require(script["JVM Debug"])
const ClassDecoder = require(script["Class Binary Decoder"])
const BufferWriter = require(script["Buffer Writer"])
const Types = require(script.Types)

const HttpService = game:GetService("HttpService")

const function DownloadClass(Name: string): Types.ClassFile?
	const OK, Data = pcall(HttpService.GetAsync, HttpService, "http://localhost/" .. string.gsub(Name, "%.", "/") .. ".class")
	if not OK then
		return nil
	end
	return ClassDecoder(buffer.fromstring(Data))	
end

const JavaVirtualMachine = JVM.Create(DownloadClass)
const Thread = JavaVirtualMachine:CreateThread()
JavaVirtualMachine.Threads[Thread] = true
--JavaVirtualMachine.Debugging.Server.WaitForReady()
const Main, E = JavaVirtualMachine:GetClass(Thread, "MainKt")
if E then
	JVM.HandleThreadEdgeException(Thread, E)
	return
end
assert(Main)
table.insert(
	Thread.Frames,
	Thread:CreateFrame(
		Main:GetMethod("main", "()V") or error("***"),
		{}
	)
)

--const Data = BufferWriter(14)
--Data.Endian = "BIG"
--Data:WriteFixed("I8", 0)
--Data:WriteFixed("I32", 1)
--Data:WriteFixed("I8", 90)
--Data:WriteFixed("I32", 0)
--Data:WriteFixed("I32", JVM.InsertIntoReclaimable(JavaVirtualMachine.Debugging.IDs.Objects, Thread.BackingThread))
--JavaVirtualMachine.Debugging.Server:SendCommand(math.random(0, 2^31 - 1), 0, 64, 100, Data:AsBuffer())

const Throwable = JavaVirtualMachine:InitializeClass(Thread, Main)
if Throwable then
	JVM.HandleThreadEdgeException(Thread, Throwable)
	return
end

local OK, err = coroutine.resume(Thread.BackingRoutine)
if not OK then
	warn("Failed to start the JVM:", err)
end