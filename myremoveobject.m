function cleanedImage=myremoveobject(Picture,n)

    componentInfo=bwconncomp(Picture);
    cleanedImage=Picture;
    componentSizes=cellfun(@numel,componentInfo.PixelIdxList);
    removedPixels=vertcat(componentInfo.PixelIdxList{componentSizes<n | componentSizes>2100});
    cleanedImage(removedPixels)=0;
end
