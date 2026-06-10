--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])
const Throwable = require(script.Parent.Throwable)

const function currentThread(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = Frame.Thread.BackingThread
end

const function getStackTrace(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return, Frame.Exception = Throwable.GetStackTrace(self, Frame)
end

return {
	["currentThread.()Ljava/lang/Thread;"] = currentThread,
	["getStackTrace.()[Ljava/lang/StackTraceElement;"] = getStackTrace
}