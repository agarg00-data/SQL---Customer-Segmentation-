USE hospitalSummary
SELECT * FROM dbo.appointments;
SELECT * FROM dbo.clinics;
SELECT * FROM dbo.doctors;
SELECT * FROM dbo.financial_data;
SELECT * FROM dbo.patients;

/*Question 1: Calculate the average delay (in minutes) between the scheduled appointment time and the actual arrival time for each clinic. Rank the clinics based on the highest average delay. */
-- Step 1: Calculate delay in minutes for each appointment
WITH Delay_CTE AS (
    SELECT 
        c.clinic_name,
        DATEDIFF(MINUTE, a.appointment_time, a.arrival_time) AS delay_minutes
    FROM appointments a
    JOIN clinics c ON a.clinic_id = c.clinic_id
),

-- Step 2: Average delay per clinic
AvgDelay_CTE AS (
    SELECT 
        clinic_name,
        AVG(delay_minutes) AS avg_delay
    FROM Delay_CTE
    GROUP BY clinic_name
),

-- Step 3: Rank clinics by highest average delay
Ranked_CTE AS (
    SELECT 
        clinic_name,
        avg_delay,
        RANK() OVER (ORDER BY avg_delay DESC) AS rank_by_delay
    FROM AvgDelay_CTE
)

-- Step 4: Final output
SELECT *
FROM Ranked_CTE
ORDER BY rank_by_delay;



/*Question 2: Identify patients who: Arrived more than 15 minutes late, OR Whose appointments were not completed within 30 minutes after the scheduled time. Return their names, number of such occurrences, and percentage over total appointments.*/

WITH CTE1 AS (
    SELECT 
        p.patient_id,
        p.patient_first_name,
        p.patient_last_name,
        a.appointment_id,
        -- Check late arrival
        CASE 
            WHEN DATEDIFF(MINUTE, a.appointment_time, a.arrival_time) > 15 THEN 1
            ELSE 0
        END AS is_late_arrival,
        -- Check appointment duration over 30 mins
        CASE 
            WHEN DATEDIFF(MINUTE, a.appointment_time, a.completed_time) > 30 THEN 1
            ELSE 0
        END AS is_long_appointment
    FROM appointments a
    JOIN patients p ON a.patient_id = p.patient_id
),
CTE2 AS (
    SELECT 
        patient_first_name,
        patient_last_name,
        COUNT(*) AS total_issues
    FROM CTE1
    WHERE is_late_arrival = 1 OR is_long_appointment = 1
    GROUP BY patient_first_name, patient_last_name
),
total_appointments AS (
    SELECT COUNT(*) AS total_count
    FROM appointments
)
SELECT 
    c.patient_first_name,
    c.patient_last_name,
    c.total_issues,
    ROUND(100.0 * c.total_issues / t.total_count, 2) AS percentage_of_total
FROM CTE2 c
CROSS JOIN total_appointments t
ORDER BY c.total_issues DESC;
/*WITH CTE1 AS (
  SELECT 
  p.patient_first_name,
  DATEDIFF(MINUTE ,  a.appointment_time, a.arrival_time) AS arrived_minutes,
  DATEDIFF(MINUTE, a.appointment_time,a.completed_time) AS appoint_minutes
  FROM appointments a
  JOIN patients p ON a.patient_id = p.patient_id
  WHERE DATEPART(MINUTE, a.arrival_time) > 15 OR DATEDIFF(MINUTE, a.completed_time,a.arrival_time)>30),
 CTE2 AS(
  SELECT patient_first_name,
        COUNT(*) AS total_issues
    FROM CTE1
    GROUP BY patient_first_name
)
SELECT * FROM CTE1 */
/*Question 3: For each doctor, calculate: Total number of appointments, Average appointment duration (from arrival to completion), Number of patients seen more than once. Sort by doctors with the most repeat patients.*/
WITH doctor_appoint AS (
  SELECT 
  d.first_name, d.last_name,
  COUNT(a.appointment_id) AS total_appointments,
  DATEDIFF(MINUTE, a.completed_time, a.arrival_time) AS average_appointment_duration
  FROM appointments a
  JOIN doctors d ON d.doctor_id = a.doctor_id
   GROUP BY d.first_name , d.last_name
   ),
repeated_patient AS(
SELECT d.doctor_id, p.patient_id
COUNT(DISTINCT p.patient_id) AS no_of_patients_selcted,
GROUP BY d.doctor_id, p.patient_id



 )
 */
  
/*Question 4: Find the busiest weekday (Monday–Sunday) for each clinic based on number of appointments. Return clinic name, weekday, and appointment count.*/
WITH busisest_weekday AS
( SELECT c.clinic_name, 
          c.clinic_id,
		  DATENAME(WEEKDAY, a.appointment_date) AS weekday_name
		  FROM appointments a
    JOIN clinics c ON a.clinic_id = c.clinic_id
	
	 )
SELECT 
    bw.weekday_name,
    bw.clinic_name,
    bw.clinic_id,
    COUNT(a.appointment_id) OVER (PARTITION BY weekday_name) AS appoint_count
FROM busisest_weekday bw
JOIN appointments a ON a.clinic_id = bw.clinic_id
GROUP BY bw.clinic_id, bw.clinic_name,bw.weekday_name,a.appointment_id
ORDER BY appoint_count DESC;


/*Question 5: List the top 5 patients with the most appointments. Show: Full name, Total appointment count, A category: “Frequent” (>10 appointments) or “Occasional” (≤10 appointments)*/

WITH top_patient AS 
(
SELECT p.patient_first_name,
p.patient_last_name,
COUNT(a.appointment_id) OVER (PARTITION BY p.patient_first_name, p.patient_last_name ) AS total_appoint_count
FROM patients p 
JOIN appointments a 
ON a.patient_id = p.patient_id


),
ranked1 AS (
 SELECT
 patient_first_name,
	   patient_last_name,
       total_appoint_count,
        ROW_NUMBER() OVER ( PARTITION BY patient_first_name,
	   patient_last_name
            ORDER BY total_appoint_count DESC

       
) AS rn1
FROM top_patient
)

SELECT TOP 5
    patient_first_name,
    patient_last_name,
    SUM(total_appoint_count) AS total_appoint_count,
    CASE 
        WHEN SUM(total_appoint_count) > 10 THEN 'Frequent'
        ELSE 'Occasional'
    END AS category
FROM ranked1
GROUP BY patient_first_name, patient_last_name
ORDER BY total_appoint_count DESC;



/*Question 6: Group appointments into time windows and count the number per window per clinic: Morning: before 12:00 PM, Afternoon: 12:00 PM–5:00 PM, Evening: after 5:00 PM.*/
WITH  TIME_WINDOW  AS(

SELECT c.clinic_id,c.clinic_name,
   a.appointment_id AS appointment_time_count ,a.appointment_time,
	CASE 
	  WHEN CAST(a.appointment_time AS TIME) < '12:00:00' THEN 'Morning'
        WHEN CAST(a.appointment_time AS TIME) BETWEEN '12:00:00' AND '17:00:00' THEN 'Afternoon'
        ELSE 'Evening'
    END AS time_window
	FROM clinics c 
	JOIN appointments a 
	ON a.clinic_id = c.clinic_id
	
	),
GROUP_WINDOW AS (
    SELECT 
        clinic_name, 
        time_window,
        COUNT(*) AS appointment_time_count
    FROM TIME_WINDOW
    GROUP BY clinic_name, time_window
)
SELECT * 
FROM GROUP_WINDOW
ORDER BY clinic_name, time_window;
/*Question 7: Show the monthly appointment count trend for each clinic for the past year. Return: clinic_name, year_month, appointment_count */
WITH month_report AS (
    SELECT 
        c.clinic_name,
        a.appointment_id,
        FORMAT(a.appointment_date, 'yyyy-MM') AS year_month
    FROM clinics c 
    JOIN appointments a 
        ON a.clinic_id = c.clinic_id
),
GROUP_WINDOW1 AS (
    SELECT 
        clinic_name, 
        year_month,
        COUNT(*) AS appointment_time_count1
    FROM month_report
    GROUP BY clinic_name, year_month
)
SELECT * 
FROM GROUP_WINDOW1
ORDER BY clinic_name, year_month;

/*Question 8: For each doctor, calculate the ratio of: Appointments where patients arrived on time or early. Appointments where patients arrived late. Return the doctor’s full name and the ratio (early_or_on_time : late).*/
WITH doctor_appointment_ratio AS
(
    SELECT 
        p.patient_first_name,
        p.patient_last_name,
        p.patient_id,
        CONCAT(d.first_name, ' ', d.last_name) AS doctor_full_name,
        DATEDIFF(MINUTE, a.appointment_time, a.arrival_time) AS Minutes,
        CASE
            WHEN CAST(a.arrival_time AS TIME) = CAST(a.appointment_time AS TIME) THEN 'On Time'
            WHEN CAST(a.arrival_time AS TIME) < CAST(a.appointment_time AS TIME) THEN 'Early'
            WHEN CAST(a.arrival_time AS TIME) > CAST(a.appointment_time AS TIME) THEN 'Late'
        END AS arrival_status
    FROM appointments a
    JOIN patients p
        ON p.patient_id = a.patient_id
    LEFT JOIN doctors d
        ON d.doctor_id = a.doctor_id
),
Ratio AS
(
    SELECT 
        doctor_full_name,
        COUNT(*) AS total_appointments,
        SUM(CASE WHEN arrival_status = 'Late' THEN 1 ELSE 0 END) AS late_count,
        CAST(SUM(CASE WHEN arrival_status = 'Late' THEN 1 ELSE 0 END) AS FLOAT) 
            / COUNT(*) AS late_ratio
    FROM doctor_appointment_ratio
    GROUP BY doctor_full_name
)
SELECT * 
FROM Ratio
ORDER BY late_ratio DESC;




WITH doctor_appointment_ratio AS
(
    SELECT 
        p.patient_first_name,
        p.patient_last_name,
        p.patient_id,
        CONCAT(d.first_name, ' ', d.last_name) AS doctor_full_name,
        DATEDIFF(MINUTE, a.appointment_time, a.arrival_time) AS Minutes,
        CASE
            WHEN CAST(a.arrival_time AS TIME) = CAST(a.appointment_time AS TIME) THEN 'On Time'
            WHEN CAST(a.arrival_time AS TIME) < CAST(a.appointment_time AS TIME) THEN 'Early'
            WHEN CAST(a.arrival_time AS TIME) > CAST(a.appointment_time AS TIME) THEN 'Late'
        END AS arrival_status
    FROM appointments a
    JOIN patients p
        ON p.patient_id = a.patient_id
    LEFT JOIN doctors d
        ON d.doctor_id = a.doctor_id
),
Ratio AS
(
    SELECT 
        doctor_full_name,
        COUNT(*) AS total_appointments,
        SUM(CASE WHEN arrival_status = 'Late' THEN 1 ELSE 0 END) AS late_count,
        SUM(CASE WHEN arrival_status IN ('Early', 'On Time') THEN 1 ELSE 0 END) AS early_on_count,
        CAST(SUM(CASE WHEN arrival_status IN ('Early', 'On Time') THEN 1 ELSE 0 END) AS FLOAT) / COUNT(*) AS early_on_ratio,
        CAST(SUM(CASE WHEN arrival_status = 'Late' THEN 1 ELSE 0 END) AS FLOAT) / COUNT(*) AS late_ratio
    FROM doctor_appointment_ratio
    GROUP BY doctor_full_name
)
SELECT 
    doctor_full_name,
    CONCAT(CAST(early_on_ratio AS DECIMAL(5,2)), ' : ', CAST(late_ratio AS DECIMAL(5,2))) AS arrival_ratio
FROM Ratio;




















WITH CTE1 AS (
    SELECT 
        p.patient_id,
        p.patient_first_name,
        p.patient_last_name,
        a.appointment_id,
        -- Check late arrival
        CASE 
            WHEN DATEDIFF(MINUTE, a.appointment_time, a.arrival_time) > 15 THEN 1
            ELSE 0
        END AS is_late_arrival,
        -- Check appointment duration over 30 mins
        CASE 
            WHEN DATEDIFF(MINUTE, a.appointment_time, a.completed_time) > 30 THEN 1
            ELSE 0
        END AS is_long_appointment
    FROM appointments a
    JOIN patients p ON a.patient_id = p.patient_id
),
CTE2 AS (
    SELECT 
        patient_first_name,
        patient_last_name,
        COUNT(*) AS total_issues
    FROM CTE1
    WHERE is_late_arrival = 1 OR is_long_appointment = 1
    GROUP BY patient_first_name, patient_last_name
),
total_appointments AS (
    SELECT COUNT(*) AS total_count
    FROM appointments
)
SELECT 
    c.patient_first_name,
    c.patient_last_name,
    c.total_issues,
    ROUND(100.0 * c.total_issues / t.total_count, 2) AS percentage_of_total
FROM CTE2 c
CROSS JOIN total_appointments t
ORDER BY c.total_issues DESC;

WITH doctor_appointments AS (
    SELECT 
        d.doctor_id,
        d.first_name,
        d.last_name,
        a.patient_id,
        a.appointment_id,
        DATEDIFF(MINUTE, a.arrival_time, a.completed_time) AS appointment_duration
    FROM appointments a
    JOIN doctors d ON a.doctor_id = d.doctor_id
)
/*SELECT * FROM doctor_appointments*/


repeat_patients AS (
    SELECT 
        doctor_id,
        patient_id
    FROM doctor_appointments
    GROUP BY doctor_id, patient_id
    HAVING COUNT(*) > 1
),


summary AS (
    SELECT 
        doctor_id,
        COUNT(appointment_id) AS total_appointments,
        ROUND(AVG(appointment_duration), 2) AS avg_duration
    FROM doctor_appointments
    GROUP BY doctor_id
)
SELECT 
    s.doctor_id,
    d.first_name,
    d.last_name,
    s.total_appointments,
    s.avg_duration,
    COUNT(DISTINCT rp.patient_id) AS patients_seen_more_than_once
FROM summary s
JOIN doctors d ON s.doctor_id = d.doctor_id
LEFT JOIN repeat_patients rp ON s.doctor_id = rp.doctor_id
GROUP BY s.doctor_id, d.first_name, d.last_name, s.total_appointments, s.avg_duration
ORDER BY s.total_appointments DESC;

WITH weekday_counts AS (
    SELECT 
        c.clinic_name,
        DATENAME(WEEKDAY, a.appointment_date) AS weekday_name,
        COUNT(a.appointment_id) AS appoint_count
    FROM appointments a
    JOIN clinics c 
        ON a.clinic_id = c.clinic_id
    GROUP BY c.clinic_name, DATENAME(WEEKDAY, a.appointment_date)
),
ranked AS (
    SELECT 
        clinic_name,
        weekday_name,
        appoint_count,
        ROW_NUMBER() OVER (
            PARTITION BY clinic_name 
            ORDER BY appoint_count DESC
        ) AS rn
    FROM weekday_counts
)
SELECT * FROM ranked;
SELECT 
    clinic_name,
    weekday_name,
    appoint_count
FROM ranked
WHERE rn = 1
ORDER BY appoint_count DESC;


WITH patient_counts AS (
    SELECT 
        CONCAT(p.patient_first_name, ' ', p.patient_last_name) AS full_name,
        COUNT(a.appointment_id) AS total_appoint_count
    FROM patients p
    JOIN appointments a 
        ON a.patient_id = p.patient_id
    GROUP BY p.patient_first_name, p.patient_last_name
),
ranked AS (
    SELECT 
        full_name,
        total_appoint_count,
        CASE 
            WHEN total_appoint_count > 10 THEN 'Frequent'
            ELSE 'Occasional'
        END AS category,
        ROW_NUMBER() OVER (ORDER BY total_appoint_count DESC) AS rn
    FROM patient_counts
)
SELECT 
    full_name,
    total_appoint_count,
    category
FROM ranked
WHERE rn <= 5
ORDER BY total_appoint_count DESC;





