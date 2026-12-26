function [segmentLabels, segmentCount] = mysegmentation(binaryMask)  

connComp = bwconncomp(binaryMask, 8);  
segmentCount = connComp.NumObjects;  
 
segmentLabels = labelmatrix(connComp);  

boxStats = regionprops(connComp, 'BoundingBox');  

subplot(2,3,6);  
imshow(binaryMask);  
hold on;  

for idx = 1:segmentCount  
    segmentBox = boxStats(idx).BoundingBox;  
    rectangle('Position', segmentBox, 'EdgeColor', 'g', 'LineWidth', 2);  
end  

hold off;  

end
