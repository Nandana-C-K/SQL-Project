USE hospitalrecords_db;

describe table doctors;
SELECT doctor_id, COUNT(*)
FROM doctors
GROUP BY doctor_id
HAVING COUNT(*) > 1;

describe table patients;
SELECT patient_id, COUNT(*)
FROM patients
GROUP BY patient_id
HAVING COUNT(*) > 1;

describe table transactions;
SELECT transaction_id, COUNT(*)
FROM transactions
GROUP BY transaction_id
HAVING COUNT(*) > 1;

select * from doctors;
select * from patients;
select * from transactions;

-- ========== BASIC ==========
-- 1. What is the total billed amount?
SELECT SUM(amount) AS total_billed FROM transactions;

-- 2. How much money is in each payment status?
SELECT payment_status, COUNT(*) AS bills, SUM(amount) AS total
FROM transactions GROUP BY payment_status;

-- 3. What are the 10 most common diseases?
SELECT disease, COUNT(*) AS patients FROM patients
GROUP BY disease ORDER BY patients DESC LIMIT 10;

-- 4. How many OPD and IPD patients are there?
SELECT patient_type, COUNT(*) AS patients FROM patients GROUP BY patient_type;

-- 5. What is the average rating for each patient category?
SELECT patient_category, ROUND(AVG(patient_rating),2) AS avg_rating
FROM patients GROUP BY patient_category;

-- ========== INTERMEDIATE ==========
-- 6. Which departments bill the most?
SELECT d.department, SUM(t.amount) AS revenue
FROM transactions t JOIN doctors d ON t.doctor_id = d.doctor_id
GROUP BY d.department ORDER BY revenue DESC;

-- 7. Which 10 doctors have the most patients? (LEFT JOIN keeps doctors with none)
SELECT d.doctor_id, d.doctor_name, COUNT(p.patient_id) AS patients
FROM doctors d LEFT JOIN patients p ON d.doctor_id = p.doctor_id
GROUP BY d.doctor_id, d.doctor_name ORDER BY patients DESC LIMIT 10;

-- 8. What is the average treatment cost by age group?
SELECT CASE WHEN age IS NULL THEN 'Unknown'
WHEN age < 18 THEN 'Child'
WHEN age < 60 THEN 'Adult'
ELSE 'Senior' END AS age_group,
COUNT(*) AS patients, ROUND(AVG(treatment_cost),2) AS avg_cost
FROM patients GROUP BY age_group;

-- 9. Do OPD patients who wait longer give lower ratings?
SELECT CASE WHEN opd_waiting_time_min <= 30 THEN '0-30 min'
WHEN opd_waiting_time_min <= 60 THEN '31-60 min'
ELSE 'Over 60 min' END AS wait_group,
COUNT(*) AS patients, ROUND(AVG(patient_rating),2) AS avg_rating
FROM patients WHERE patient_type = 'OPD' GROUP BY wait_group;

-- 10. What percentage of each department's billing is not fully paid?
SELECT d.department,ROUND(100 * SUM(CASE WHEN t.payment_status <> 'Paid' THEN t.amount ELSE 0 END)
/ SUM(t.amount), 2) AS not_fully_paid_pct
FROM transactions t JOIN doctors d ON t.doctor_id = d.doctor_id
GROUP BY d.department ORDER BY not_fully_paid_pct DESC;

-- ========== ADVANCED ==========
-- 11. Who is the top billing doctor in each department? (CTE + RANK)
WITH doctor_revenue AS (
SELECT d.department, d.doctor_id, d.doctor_name, SUM(t.amount) AS revenue
FROM transactions t JOIN doctors d ON t.doctor_id = d.doctor_id
GROUP BY d.department, d.doctor_id, d.doctor_name), ranked AS 
(SELECT *, RANK() OVER (PARTITION BY department ORDER BY revenue DESC) AS rnk
FROM doctor_revenue)SELECT department, doctor_name, revenue FROM ranked WHERE rnk = 1;

-- 12. What is the daily billing and running total? (window function)
SELECT transaction_date, SUM(amount) AS daily,
SUM(SUM(amount)) OVER (ORDER BY transaction_date) AS running_total
FROM transactions GROUP BY transaction_date ORDER BY transaction_date;

-- 13. Which patients cost more than the average? (subquery)
SELECT patient_id, disease, treatment_cost FROM patients
WHERE treatment_cost > (SELECT AVG(treatment_cost) FROM patients)
ORDER BY treatment_cost DESC;

-- 14. Which areas send more patients than an average area? (CTE + subquery)
WITH area_count AS (SELECT area, COUNT(*) AS patients FROM patients GROUP BY area)
SELECT area, patients FROM area_count
WHERE patients > (SELECT AVG(patients) FROM area_count)
ORDER BY patients DESC;

-- 15. How did billing change from the previous day? (CTE + LAG)
WITH daily AS (SELECT transaction_date, SUM(amount) AS total
FROM transactions GROUP BY transaction_date)
SELECT transaction_date, total,
total - LAG(total) OVER (ORDER BY transaction_date) AS change_from_previous
FROM daily ORDER BY transaction_date;