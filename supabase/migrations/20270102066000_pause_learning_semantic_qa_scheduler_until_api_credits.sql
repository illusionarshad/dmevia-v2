select cron.unschedule(jobid)
from cron.job
where jobname='learning-hub-semantic-qa-schedule';