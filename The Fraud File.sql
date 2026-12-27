-- ===================================================================== 
-- RedFlag — Fraud Detection Submission 
-- Student: Palak Verma | Batch: Data Science 
-- =====================================================================

USE redflag;
-- =================================================================================
-- PATTERN 1 - velocity Fraud 
-- what i am lookinf for - Users making 30 or more transactions in one day.
-- Expected suspects = 50 transactions
-- ===================================================================================

select user_id, date(txn_time) as txn_date , count(*) as total_transaction from transactions 
group by 
user_id ,date(txn_time) 
having count(*) >= 30 
order by total_transaction desc ;

-- My findings: 50 suspect user-days flagged.
-- Top 3 fraudsters by transaction count: user 14556 (60 txns on 2024-05-28), 
-- user 14569 (60 txns on 2024-04-03), user 14559 (59 txns on 2024-06-04).

-- ==============================================================================
-- PATTERN 2 · ROUND-AMOUNT CLUSTERING 
-- What i am looking for= Users making 15 or more transactions with round amounts.
-- Expected suspects = 25 suspect user
-- ===============================================


SELECT
    user_id,
    COUNT(*) AS total_round_transactions,
    SUM(amount) AS total_amount
FROM transactions
WHERE amount IN (100, 200, 500, 1000, 2000, 5000, 10000)
GROUP BY user_id
HAVING COUNT(*) >= 15
ORDER BY total_round_transactions DESC;

-- My findings: 25 suspect user 
-- top 3 user by transaction count = user 14533 (30 total transaction and total_ amount 53800), 
-- user 14534 ( 30 total transaction and total_ amount 80800), user 14535 (30 total transaction and total_ amount 99200).

-- ===================================================================================
-- PATTERN 3= Card Testing
-- What i am looking for = Users making 30 or more transactions below ₹10 in one day.
-- ===================================================================================


SELECT
    user_id,
    DATE(txn_time) AS txn_date,
    COUNT(*) AS total_small_transactions,
    SUM(amount) AS total_amount
FROM transactions
WHERE amount < 10
GROUP BY
    user_id,
    DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY total_small_transactions DESC;
-- My findings: 20 suspect user 
-- top 3 user by transaction count = user 14569 (60 txns on 2024-04-03 and total_ amount 323.58), 
-- user 14556 ( 60 txns on 2024-05-28 and total_ amount 302.53), user 14564 (59 txns on 2024-02-15 and total_ amount 287.23).

-- ====================================================================
-- PATTERN 4 =Failed-Then-Succeeded 
-- What you need to detect = Users having 20+ failed transactions.
-- ===================================================================

    

SELECT
    user_id,
    COUNT(*) AS total_failed_transactions,
    SUM(CASE WHEN status = 'SUCCESS' THEN 1 ELSE 0 END)
        AS total_success_transactions
FROM transactions
GROUP BY user_id
HAVING
    SUM(CASE WHEN status = 'FAILED' THEN 1 ELSE 0 END) >= 20
    AND SUM(CASE WHEN status = 'SUCCESS' THEN 1 ELSE 0 END) >= 1
ORDER BY total_failed_transactions DESC;

-- My findings: 25 suspect user 
-- top 3 user by transaction count = user 14595 (total_fail _transaction 70 and total_success_transaction 35), 
-- user 14593 ( total_fail _transaction 68 and total_success_transaction 34), user 14576 (total_fail _transaction 66 and total_success_transaction 33).

-- ============================================================================================= 
-- PATTERN 5 = Odd-Hour Concentration
-- Users making 80% or more transactions between 2 AM and 5 AM, with at least 30 transactions.
-- =============================================================================================

SELECT
    user_id,
    COUNT(*) AS total_transactions,
    SUM(HOUR(txn_time) BETWEEN 2 AND 5) AS odd_hour_transactions,
    ROUND(100 * SUM(HOUR(txn_time) BETWEEN 2 AND 5) / COUNT(*), 2) AS odd_hour_percentage
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 30 AND odd_hour_percentage >= 80
ORDER BY odd_hour_percentage DESC;

-- My findings: 20 suspect user 
-- top 3 user by transaction count = user 14606 (total_transaction 52 ,  odd_hour_transaction 49 and odd_hours_percentage 94.23), 
-- user 14609 ( total_transaction 48 ,  odd_hour_transaction 45 and odd_hours_percentage 93.75) 
--  user 14608 (total_transaction 63 ,  odd_hour_transaction 58 and odd_hours_percentage 92.06).

-- =======================================================================
-- PATTERN 6 = Mule Accounts
-- what i an looking for = Accounts involved in suspicious money transfers.
-- ========================================================================


SELECT
    user_id,
    COUNT(*) AS total_credit_transactions
FROM transactions
WHERE txn_type = 'CREDIT'
GROUP BY user_id
HAVING COUNT(*) >= 8
ORDER BY total_credit_transactions DESC;
-- My findings: 30 suspect user 
-- top 3 user by transaction count = user 14630 (15 total_credit_transaction), 
-- user 14637 ( 15 total_credit_transaction) , user 14640 (15 total_credit_transaction).

-- ===============================================================================
-- PATTERN 7 = Refund Abuse
-- what i am looking for = Users with 20 or more transactions and a refund ratio above 40%.
-- ========================================================================================


SELECT
    user_id,
    COUNT(*) AS total_transactions,

    SUM(txn_type = 'REFUND') AS total_refunds,

    ROUND(
        100 * SUM(txn_type = 'REFUND') / COUNT(*),
        2
    ) AS refund_percentage

FROM transactions
GROUP BY user_id
HAVING
    COUNT(*) >= 20
    AND refund_percentage > 40

ORDER BY refund_percentage DESC;

-- My findings: 24 suspect user 
-- top 3 user by transaction count = user 14662 (total_transaction 39 , total_refund  25  and refun_percentage 64.10), 
-- user 14670 ( total_transaction 50 , total_refund  32  and refun_percentage 64) ,
-- user 14665 (total_transaction 36 , total_refund  23  and refun_percentage 63.89).


-- =======================================================================================
-- PATTERN 8 = Merchant Collusion
-- what i am looking for = Merchants where the top 5 users generate more than 60% of transaction value.
-- =======================================================================================

WITH user_merchant AS (
    SELECT merchant_id, user_id, SUM(amount) AS user_amount
    FROM transactions
    GROUP BY merchant_id, user_id
),
ranked_users AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY merchant_id
               ORDER BY user_amount DESC
           ) AS user_rank
    FROM user_merchant
)
SELECT
    merchant_id,
    ROUND(
        100 * SUM(CASE WHEN user_rank <= 5 THEN user_amount ELSE 0 END)
        / SUM(user_amount), 2
    ) AS top_5_percentage
FROM ranked_users
GROUP BY merchant_id
HAVING top_5_percentage > 60
ORDER BY top_5_percentage DESC;

-- My findings: 15 suspect user 
-- top 3 user by transaction count =   12 merchant_id (99.91 top_5_ percentage),8 merchant_id (99.87 top_5_ percentage),
-- and 13 merchant_id (99.85 top_5_ percentage).

-- =======================================================================================
-- PATTERN 9= Just-Under-Threshold
-- what i am looking for =Users making 10 or more transactions of exactly ₹9,999.
-- =========================================================================================

SELECT
    user_id,
    COUNT(*) AS total_transactions,
    SUM(amount) AS total_amount
FROM transactions
WHERE amount = 9999
GROUP BY user_id
HAVING COUNT(*) >= 10
ORDER BY total_transactions DESC;

-- My findings: 20 suspect user 
-- top 3 user by transaction count =   14680 user_id (25 total_transaction and total_amount 249975),
-- 14690 user_id (25 total_transaction and total_amount 249975) and 14693 user_id (22 total_transaction and total_amount 219978).

-- =======================================================================================
-- PATTERN 10 = Dormant-Then-Active
-- what i am looking for = Accounts inactive for 90+ days that suddenly become active
-- ========================================================================================

WITH activity AS (
    SELECT
        user_id,
        txn_time,
        LAG(txn_time) OVER (
            PARTITION BY user_id
            ORDER BY txn_time
        ) AS previous_txn
    FROM transactions
)
SELECT
    user_id,
    previous_txn,
    txn_time AS resumed_txn,
    DATEDIFF(txn_time, previous_txn) AS inactive_days
FROM activity
WHERE DATEDIFF(txn_time, previous_txn) >= 90
ORDER BY inactive_days DESC;

-- My findings: 174 suspect user 
-- top 3 user by transaction count =   14708 user_id (previous_txn 2024-01-10 16:10:00, resumed_txn 2024-06-24 00:25:00 and inactive_day 166),
-- 14719 user_id (previous_txn 2024-01-24 15:27:00, resumed_txn 2024-06-25 00:46:00 and inactive_day 153),
-- and 14707 user_id (previous_txn 2024-01-21 14:03:00, resumed_txn 2024-06-19 04:15:00 and inactive_day 150).


-- ========================================================================================
-- PATTERN 11 = Velocity Spike
-- what i am looking for = Users whose peak monthly transactions are at least 5 times their average.
-- ==========================================================================================


WITH monthly AS (
    SELECT
        user_id,
        DATE_FORMAT(txn_time, '%Y-%m') AS txn_month,
        COUNT(*) AS total_transactions
    FROM transactions
    GROUP BY user_id, DATE_FORMAT(txn_time, '%Y-%m')
),
stats AS (
    SELECT
        user_id,
        MAX(total_transactions) AS peak_month,
        AVG(total_transactions) AS avg_month
    FROM monthly
    GROUP BY user_id
)
SELECT
    user_id,
    peak_month,
    ROUND(avg_month, 2) AS avg_month,
    ROUND(peak_month / avg_month, 2) AS spike_ratio
FROM stats
WHERE peak_month >= 5 * avg_month
ORDER BY spike_ratio DESC;

-- My findings: 3 suspect user 
-- all  3 user by transaction count =   14517 user_id(41 peak_month , avg_month 8 and spike_ratio 5.13) , 
-- 14504 user_id(45 peak_month , avg_month 8.83 and spike_ratio 5.09),
-- and 14528 user_id(39 peak_month , avg_month 7.67 and spike_ratio 5.09).


-- =========================================================================================
-- PATTERN 12 = Geographic Impossibility
-- what i am looking for = Users transacting in two different cities within 60 minutes.
-- =======================================================================================

SELECT
    t1.user_id,
    t1.city AS first_city,
    t2.city AS second_city,
    t1.txn_time AS first_time,
    t2.txn_time AS second_time
FROM transactions t1
JOIN transactions t2
    ON t1.user_id = t2.user_id
    AND t1.txn_id < t2.txn_id
WHERE
    t1.city <> t2.city
    AND TIMESTAMPDIFF(MINUTE, t1.txn_time, t2.txn_time)
        BETWEEN 0 AND 60
ORDER BY t1.user_id;


-- My findings: 81 suspect user 
-- top 3 user by transaction count =   14741 user_id(first_city is Jaipur , second_city is Pune , first_time  2024-05-20 11:43:20 and second_time  2024-05-20 12:11:20 ) ,
-- 14741 user_id(first_city is vadodara , second_city is Thiruvananthapuram , first_time  2024-03-13 12:33:23 and second_time 2024-03-13 13:03:23 ),
-- and 14741 user_id(first_city is chandigarh , second_city is Pune , first_time  2024-03-27 17:06:21 and second_time  2024-03-27 17:53:21).

