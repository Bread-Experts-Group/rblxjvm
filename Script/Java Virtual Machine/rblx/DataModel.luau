--!strict
const JVMTypes = require(script.Parent.Parent.Parent["JVM Types"])

const function getPlaceId(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const DataModelObject = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const BackingObject = DataModelObject:GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	Frame.Return = ((BackingObject :: any)._OBJECT :: DataModel).PlaceId
end

return {
	["getPlaceId.()D"] = getPlaceId
}