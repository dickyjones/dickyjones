-- Who is offering which dragon, and who is flying what until when. Plain
-- bookkeeping with the clock passed in; Main moves the coins.
--
-- A rental only ever hands out a dragon's seed. The dragon itself never
-- leaves its owner's save, so it can't be lost.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Rentals = {}

export type Offer = { ownerId: number, uid: number, price: number, minutes: number }
export type Rental = {
	renterId: number,
	ownerId: number?, -- nil for stable dragons, or once the owner has left
	uid: number?,
	seed: number,
	endsAt: number,
	warned: boolean?,
}
export type Book = { offers: { [string]: Offer }, rentals: { [number]: Rental } }

local function key(ownerId: number, uid: number): string
	return ownerId .. ":" .. uid
end

function Rentals.New(): Book
	return { offers = {}, rentals = {} }
end

function Rentals.ValidPrice(price: any): boolean
	return type(price) == "number" and price == price and price % 1 == 0 and price >= Config.MinRent and price <= Config.MaxRent
end

function Rentals.List(book: Book, ownerId: number, uid: number, price: any, minutes: any): (boolean, string)
	if not Rentals.ValidPrice(price) then
		return false, `Pick a price from {Config.MinRent} to {Config.MaxRent} coins.`
	end
	if not table.find(Config.RentMinutes, minutes) then
		return false, "Pick 5, 10 or 15 minutes."
	end
	if Rentals.IsOut(book, ownerId, uid) then
		return false, "That dragon is out on a rental right now."
	end
	book.offers[key(ownerId, uid)] = { ownerId = ownerId, uid = uid, price = price, minutes = minutes }
	return true, "Up for rent!"
end

function Rentals.Unlist(book: Book, ownerId: number, uid: number)
	book.offers[key(ownerId, uid)] = nil
end

function Rentals.Offer(book: Book, ownerId: number, uid: number): Offer?
	return book.offers[key(ownerId, uid)]
end

-- The rental that has this dragon out, if any.
function Rentals.IsOut(book: Book, ownerId: number, uid: number): Rental?
	for _, rental in book.rentals do
		if rental.ownerId == ownerId and rental.uid == uid then
			return rental
		end
	end
	return nil
end

function Rentals.Of(book: Book, renterId: number): Rental?
	return book.rentals[renterId]
end

-- Rents a player's dragon. Returns the rental, or nil and why not.
-- `expected` is the price the renter was shown, so it can't change on them.
function Rentals.Rent(book: Book, renterId: number, ownerId: number, uid: number, seed: number, now: number, coins: number, expected: number?): (Rental?, string)
	local offer = book.offers[key(ownerId, uid)]
	if not offer then
		return nil, "That dragon isn't for rent any more."
	end
	if renterId == ownerId then
		return nil, "That's your own dragon!"
	end
	if expected and expected ~= offer.price then
		return nil, "The price just changed. Have another look!"
	end
	if book.rentals[renterId] then
		return nil, "You already have a rental. Give it back first."
	end
	if Rentals.IsOut(book, ownerId, uid) then
		return nil, "Someone else is flying that dragon."
	end
	if coins < offer.price then
		return nil, `You need {offer.price} coins.`
	end
	local rental: Rental = { renterId = renterId, ownerId = ownerId, uid = uid, seed = seed, endsAt = now + offer.minutes * 60 }
	book.rentals[renterId] = rental
	return rental, ""
end

function Rentals.RentStable(book: Book, renterId: number, seed: number, price: number, now: number, coins: number): (Rental?, string)
	if book.rentals[renterId] then
		return nil, "You already have a rental. Give it back first."
	end
	if coins < price then
		return nil, `You need {price} coins.`
	end
	local rental: Rental = { renterId = renterId, seed = seed, endsAt = now + Config.StableMinutes * 60 }
	book.rentals[renterId] = rental
	return rental, ""
end

function Rentals.End(book: Book, renterId: number): Rental?
	local rental = book.rentals[renterId]
	book.rentals[renterId] = nil
	return rental
end

-- Ends and returns every rental whose time is up.
function Rentals.Expire(book: Book, now: number): { Rental }
	local ended = {}
	for renterId, rental in book.rentals do
		if now >= rental.endsAt then
			table.insert(ended, rental)
			book.rentals[renterId] = nil
		end
	end
	return ended
end

-- The owner left. Their offers go, but anyone mid-flight keeps the time they
-- paid for.
function Rentals.ForgetOwner(book: Book, ownerId: number)
	for k, offer in book.offers do
		if offer.ownerId == ownerId then
			book.offers[k] = nil
		end
	end
	for _, rental in book.rentals do
		if rental.ownerId == ownerId then
			rental.ownerId = nil
			rental.uid = nil
		end
	end
end

return Rentals
