function doors = addDoor(doors, p1, p2, name)
    door.id   = numel(doors) + 1;
    door.name = name;
    door.p1   = p1;
    door.p2   = p2;

    doors = [doors, door];
end