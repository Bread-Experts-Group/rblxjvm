--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])

const function ceil(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.ceil(Frame.LocalVariables[0] :: number)
end

const function log(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.log(Frame.LocalVariables[0] :: number)
end

const function pow(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.pow(Frame.LocalVariables[0] :: number, Frame.LocalVariables[2] :: number)
end

const function sqrt(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.sqrt(Frame.LocalVariables[0] :: number)
end

const function floor(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.floor(Frame.LocalVariables[0] :: number)
end

return {
	["ceil.(D)D"] = ceil,
	["log.(D)D"] = log,
	["pow.(DD)D"] = pow,
	["sqrt.(D)D"] = sqrt,
	["floor.(D)D"] = floor
}