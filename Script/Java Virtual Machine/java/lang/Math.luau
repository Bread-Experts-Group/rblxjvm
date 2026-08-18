--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])

const function ceil(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.ceil(Frame.LocalVariables[0] :: number)
end

const function log(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.log(Frame.LocalVariables[0] :: number)
end

const function log10(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.log10(Frame.LocalVariables[0] :: number)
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

const function round(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.round(Frame.LocalVariables[0] :: number)
end

const function atan(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.atan(Frame.LocalVariables[0] :: number)
end

const function atan2(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.atan2(Frame.LocalVariables[0] :: number, Frame.LocalVariables[2] :: number)
end

const function acos(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.acos(Frame.LocalVariables[0] :: number)
end

const function cos(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.cos(Frame.LocalVariables[0] :: number)
end

const function cosh(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.cosh(Frame.LocalVariables[0] :: number)
end

const function sin(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.sin(Frame.LocalVariables[0] :: number)
end

const function exp(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.exp(Frame.LocalVariables[0] :: number)
end

const function abs(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.abs(Frame.LocalVariables[0] :: number)
end

-- 64 bit numbers
const function max64(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.max(Frame.LocalVariables[0] :: number, Frame.LocalVariables[2] :: number)
end

const function min64(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.min(Frame.LocalVariables[0] :: number, Frame.LocalVariables[2] :: number)
end

-- 32 bit numbers
const function max32(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.max(Frame.LocalVariables[0] :: number, Frame.LocalVariables[1] :: number)
end

const function min32(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = math.min(Frame.LocalVariables[0] :: number, Frame.LocalVariables[1] :: number)
end


return {
	["ceil.(D)D"] = ceil,
	["log.(D)D"] = log,
	["log10.(D)D"] = log10,
	["pow.(DD)D"] = pow,
	["sqrt.(D)D"] = sqrt,
	["floor.(D)D"] = floor,
	["round.(D)J"] = round,
	["round.(F)I"] = round,
	["atan.(D)D"] = atan,
	["atan2.(DD)D"] = atan2,
	["acos.(D)D"] = acos,
	["cos.(D)D"] = cos,
	["cosh.(D)D"] = cosh,
	["sin.(D)D"] = sin,
	["exp.(D)D"] = exp,
	["max.(DD)D"] = max64,
	["max.(JJ)J"] = max64,
	["max.(FF)F"] = max32,
	["max.(II)I"] = max32,
	["min.(DD)D"] = min64,
	["min.(JJ)J"] = min64,
	["min.(FF)F"] = min32,
	["min.(II)I"] = min32,
	["abs.(D)D"] = abs,
	["abs.(J)J"] = abs,
	["abs.(F)F"] = abs,
	["abs.(I)I"] = abs,
}
