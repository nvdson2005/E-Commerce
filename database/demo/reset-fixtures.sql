SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @now DATETIME2(3) = SYSDATETIME();

-- Reuse the customer's delivered review order and open its return window.
UPDATE o
SET OrderCode = N'DEMO-REVIEW', DeliveredAt = @now
FROM dbo.Orders o
JOIN dbo.Users u ON u.UserID = o.UserID
WHERE u.Email = N'customer@btstore.local' AND o.Status = N'delivered'
  AND o.Note = N'Seed order for review demo';
IF @@ROWCOUNT <> 1 THROW 50001, 'Expected one delivered demo order', 1;

-- End the seeded G.Skill auction so the app can finalize the existing bids
-- immediately. Other seeded auctions remain live for competing bids.
UPDATE a
SET StartsAt = DATEADD(MINUTE, -120, @now),
    EndsAt = DATEADD(MINUTE, -1, @now),
    ScheduledEndsAt = DATEADD(MINUTE, -1, @now)
FROM dbo.Auctions a
JOIN dbo.Products p ON p.ProductID = a.ProductID
JOIN dbo.Users u ON u.UserID = a.LeaderUserID
WHERE p.Slug = N'gskill-flare-x5-32gb-ddr5-6000'
  AND u.Email = N'customer3@btstore.local' AND a.BidCount = 3
  AND a.Status = N'active';
IF @@ROWCOUNT <> 1 THROW 50002, 'Expected one seeded winner-checkout auction', 1;

COMMIT TRANSACTION;
