-- CMS and other U.S. federal source effective dates are date-based.
-- Run after the full U.S. calendar day has rolled over, including Hawaii,
-- so a future-effective revision is never marked current early.
select cron.alter_job(5, schedule => '5 10 * * *');
