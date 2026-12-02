SELECT Status, COUNT(*) AS Count
FROM BookCopy
GROUP BY Status;