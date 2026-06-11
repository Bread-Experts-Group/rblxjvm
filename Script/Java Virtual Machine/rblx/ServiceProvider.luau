--!strict
const JVMTypes = require(script.Parent.Parent.Parent["JVM Types"])
const JVM = require(script.Parent.Parent.Parent["Java Virtual Machine"])

const function getService(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const Field = (Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject):GetField("backingObject", "Ljava/lang/Object;")
	const Name = (Frame.LocalVariables[1] :: JVMTypes.JavaVirtualMachineObject):GetField("value", "[C")
	const NameValue = Name.Value :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
	const ServiceProvider = Field.Value._OBJECT :: ServiceProvider
	
	const ToLoad = JVM.DecodeCharBuffer(NameValue.Data)
	if ToLoad == "AssetService" then
		const Wrapper, Throwable = JVM.CreateRBLXWrapper(Frame, game:GetService("AssetService"))
		if Throwable then
			Frame.Exception = Throwable
			return
		end
		assert(Wrapper)
		const AssetServiceClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "rblx.AssetService", self.Class.DefiningLoader)
		if Throwable then
			Frame.Exception = Throwable
			return
		end
		assert(AssetServiceClass)
		const NewService = AssetServiceClass:NewObjectUninitialized()
		table.insert(
			Frame.Thread.Frames,
			Frame.Thread:CreateFrame(
				AssetServiceClass:GetMethod("<init>", "(Ljava/lang/Object;)V") or error("***"),
				{ [0] = NewService, [1] = Wrapper }
			)
		)
		const Exec = Frame.Thread:Execute()
		if Exec.Exception then
			Frame.Exception = Exec.Exception
			return
		end
		Frame.Return = NewService
	elseif ToLoad == "HttpService" then
		const Wrapper, Throwable = JVM.CreateRBLXWrapper(Frame, game:GetService("HttpService"))
		if Throwable then
			Frame.Exception = Throwable
			return
		end
		assert(Wrapper)
		const HttpServiceClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "rblx.HttpService", self.Class.DefiningLoader)
		if Throwable then
			Frame.Exception = Throwable
			return
		end
		assert(HttpServiceClass)
		const NewService = HttpServiceClass:NewObjectUninitialized()
		table.insert(
			Frame.Thread.Frames,
			Frame.Thread:CreateFrame(
				HttpServiceClass:GetMethod("<init>", "(Ljava/lang/Object;)V") or error("***"),
				{ [0] = NewService, [1] = Wrapper }
			)
		)
		const Exec = Frame.Thread:Execute()
		if Exec.Exception then
			Frame.Exception = Exec.Exception
			return
		end
		Frame.Return = NewService
	else
		error(ToLoad)
	end
end

return {
	["getService.(Ljava/lang/String;)Lrblx/Instance;"] = getService
}