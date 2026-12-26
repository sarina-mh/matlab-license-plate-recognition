function grayImage=mygrayfun(colorImage)
    grayImage=0.299*colorImage(:,:,1)+0.578*colorImage(:,:,2)+0.114*colorImage(:,:,3);
end
