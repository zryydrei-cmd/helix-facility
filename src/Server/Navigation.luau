-- HELIX FACILITY // room graph and next-room routing. No Roblox APIs.
local Navigation = {}
Navigation.__index = Navigation

function Navigation.new(mapData)
	local self = setmetatable({}, Navigation)
	self.rooms = {}
	self.roomOrder = {}
	self.adjacency = {}
	self.doorBetween = {}
	self.nextHop = {}

	for _, room in ipairs(mapData.Rooms) do
		self.rooms[room.id] = room
		table.insert(self.roomOrder, room.id)
		self.adjacency[room.id] = {}
		self.nextHop[room.id] = {}
	end

	for _, door in ipairs(mapData.Doors) do
		local a, b = door.connects[1], door.connects[2]
		local center = Vector3.new(door.position[1], 0, door.position[2])
		self.adjacency[a][b] = center
		self.adjacency[b][a] = center
		self.doorBetween[a .. "|" .. b] = center
		self.doorBetween[b .. "|" .. a] = center
	end

	-- BFS from each room: nextHop[from][target] is the first room to walk into.
	for _, from in ipairs(self.roomOrder) do
		local queue = {}
		local head = 1
		for nb in pairs(self.adjacency[from]) do
			self.nextHop[from][nb] = nb
			table.insert(queue, nb)
		end
		while head <= #queue do
			local cur = queue[head]
			head += 1
			for nb in pairs(self.adjacency[cur]) do
				if nb ~= from and self.nextHop[from][nb] == nil then
					self.nextHop[from][nb] = self.nextHop[from][cur]
					table.insert(queue, nb)
				end
			end
		end
	end
	return self
end

function Navigation:roomAt(position)
	for _, id in ipairs(self.roomOrder) do
		local b = self.rooms[id].bounds
		if position.X >= b.x1 and position.X <= b.x2 and position.Z >= b.z1 and position.Z <= b.z2 then
			return id
		end
	end
	return nil
end

function Navigation:nextRoom(fromRoom, toRoom)
	if fromRoom == toRoom or not self.nextHop[fromRoom] then
		return nil
	end
	return self.nextHop[fromRoom][toRoom]
end

function Navigation:doorPosition(fromRoom, toRoom)
	return self.doorBetween[(fromRoom or "") .. "|" .. (toRoom or "")]
end

function Navigation:center(roomId)
	local b = self.rooms[roomId].bounds
	return Vector3.new((b.x1 + b.x2) / 2, 0, (b.z1 + b.z2) / 2)
end

function Navigation:roomForPosition(position, fallback)
	return self:roomAt(position) or fallback
end

return Navigation
