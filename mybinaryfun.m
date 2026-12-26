function binaryImage=mybinaryfun(grayImage,threshold)
    binaryImage=double(~(grayImage<threshold));
end
