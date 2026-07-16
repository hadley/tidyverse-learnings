-- Monthly Stack Overflow activity
-- Run on https://data.stackexchange.com/stackoverflow  (Azure SQL / T-SQL)
-- then click "Download CSV" and save as data/stackoverflow-monthly.csv
--
-- One row per *completed* calendar month, with counts of the main content
-- and engagement events.
--   PostTypeId: 1 = Question, 2 = Answer
--   VoteTypeId: 2 = UpMod (upvote), 3 = DownMod (downvote)
-- Each metric is aggregated to the first day of its month with
-- DATEADD(month, DATEDIFF(month, 0, <date>), 0), then joined on Month.

DECLARE @firstOfThisMonth datetime =
    DATEADD(month, DATEDIFF(month, 0, GETUTCDATE()), 0);

WITH Posts_m AS (
    SELECT DATEADD(month, DATEDIFF(month, 0, CreationDate), 0) AS [Month],
           SUM(CASE WHEN PostTypeId = 1 THEN 1 ELSE 0 END)     AS Questions,
           SUM(CASE WHEN PostTypeId = 2 THEN 1 ELSE 0 END)     AS Answers
    FROM   Posts
    WHERE  PostTypeId IN (1, 2)
    GROUP  BY DATEADD(month, DATEDIFF(month, 0, CreationDate), 0)
),
Comments_m AS (
    SELECT DATEADD(month, DATEDIFF(month, 0, CreationDate), 0) AS [Month],
           COUNT(*)                                            AS Comments
    FROM   Comments
    GROUP  BY DATEADD(month, DATEDIFF(month, 0, CreationDate), 0)
),
Votes_m AS (
    SELECT DATEADD(month, DATEDIFF(month, 0, CreationDate), 0) AS [Month],
           SUM(CASE WHEN VoteTypeId = 2 THEN 1 ELSE 0 END)     AS Upvotes,
           SUM(CASE WHEN VoteTypeId = 3 THEN 1 ELSE 0 END)     AS Downvotes
    FROM   Votes
    WHERE  VoteTypeId IN (2, 3)
    GROUP  BY DATEADD(month, DATEDIFF(month, 0, CreationDate), 0)
),
Users_m AS (
    SELECT DATEADD(month, DATEDIFF(month, 0, CreationDate), 0) AS [Month],
           COUNT(*)                                            AS NewUsers
    FROM   Users
    GROUP  BY DATEADD(month, DATEDIFF(month, 0, CreationDate), 0)
),
Badges_m AS (
    SELECT DATEADD(month, DATEDIFF(month, 0, [Date]), 0)       AS [Month],
           COUNT(*)                                            AS BadgesAwarded
    FROM   Badges
    GROUP  BY DATEADD(month, DATEDIFF(month, 0, [Date]), 0)
)
SELECT p.[Month],
       p.Questions,
       p.Answers,
       ISNULL(c.Comments,      0) AS Comments,
       ISNULL(v.Upvotes,       0) AS Upvotes,
       ISNULL(v.Downvotes,     0) AS Downvotes,
       ISNULL(u.NewUsers,      0) AS NewUsers,
       ISNULL(b.BadgesAwarded, 0) AS BadgesAwarded
FROM       Posts_m    p
LEFT JOIN  Comments_m c ON c.[Month] = p.[Month]
LEFT JOIN  Votes_m    v ON v.[Month] = p.[Month]
LEFT JOIN  Users_m    u ON u.[Month] = p.[Month]
LEFT JOIN  Badges_m   b ON b.[Month] = p.[Month]
WHERE  p.[Month] < @firstOfThisMonth     -- drop the incomplete current month
ORDER  BY p.[Month];
