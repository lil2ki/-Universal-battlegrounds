--!strict
-- ToastController : messages courts (alpha-ux.md §1.8) dans UB_ToastGui. 3 au plus (le plus ancien sort),
-- 3 s, non cliquables. Sources : UIState.toast(key, args) et le Remote Notify { key, args? } (RG-GEN-08).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("./Kit")
local UIState = require("./UIState")

local ToastController = {}

local C = Kit.C
local stack: Frame? = nil
local items: { Instance } = {}

local function show(key: string, args: { [string]: any }?)
	if stack == nil or not Kit.S.has(key) then
		return
	end
	local toast = Kit.new("Frame", {
		Name = "Toast",
		Size = UDim2.fromScale(1, C.Toast.Height),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Kit.color("Panel"),
		BackgroundTransparency = C.Transparency.Panel,
		BorderSizePixel = 0,
		Active = false,
	})
	toast.Size = UDim2.new(1, 0, 0, C.Toast.MinHeight)
	toast.AutomaticSize = Enum.AutomaticSize.Y
	Kit.corner(toast, 0, C.CornerPx)
	Kit.new("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = Kit.icon("Info"),
		Size = UDim2.fromOffset(C.Toast.IconPx, C.Toast.IconPx),
		AnchorPoint = Vector2.new(0, C.Half),
		Position = UDim2.new(0, C.MarginPx, C.Half, 0),
		Parent = toast,
	})
	local label = Kit.label(toast, "Text", {
		AP = { 0, 0 },
		Pos = { 0, 0 },
		Size = { 1, 1 },
		MaxText = C.Toast.MaxText,
	}, key, args)
	label.Position = UDim2.fromOffset(C.Toast.IconPx + C.MarginPx + C.MarginPx, 0)
	label.Size = UDim2.new(1, -(C.Toast.IconPx + C.MarginPx * (1 + 1 + 1)), 1, 0)
	toast.LayoutOrder = #items + 1
	toast.Parent = stack
	table.insert(items, toast)
	while #items > C.Toast.Max do
		table.remove(items, 1):Destroy()
	end
	task.delay(C.Toast.Duration, function()
		local index = table.find(items, toast)
		if index then
			table.remove(items, index)
		end
		toast:Destroy()
	end)
end

local function applyWidth()
	if stack then
		local width = if Kit.isTouch() then C.Toast.WidthTouch else C.Toast.Stack.Size[C.Axis.X]
		stack.Size = UDim2.fromScale(width, C.Toast.Stack.Size[C.Axis.Y])
	end
end

function ToastController.Start()
	local gui = Kit.screenGui("UB_ToastGui")
	local frame = Kit.new("Frame", { Name = "Stack", BackgroundTransparency = 1, Active = false })
	Kit.place(frame, C.Toast.Stack)
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, C.MarginPx),
		Parent = frame,
	})
	frame.Parent = gui
	stack = frame
	applyWidth()
	Kit.onProfile(applyWidth)
	UIState.onToast(show)

	local NetClient =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"):WaitForChild("Client")) :: any
	NetClient.on("Notify", function(payload: any)
		if type(payload) == "table" and type(payload.key) == "string" then
			show(payload.key, if type(payload.args) == "table" then payload.args else nil)
		end
	end)
end

return ToastController
