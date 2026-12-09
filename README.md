\# E-Commerce Sales Analytics | SQL \& Power BI



\## Project Overview



This end-to-end data analytics project analyzes the performance of a Brazilian e-commerce marketplace using the Olist dataset from 2016 to 2018.



The project transforms raw transactional data into actionable business insights through MySQL, Power Query, DAX, and interactive Power BI dashboards.



\## Business Objectives



\- Evaluate overall sales and revenue performance.

\- Identify high-performing product categories.

\- Analyze customer behavior and repeat purchasing.

\- Evaluate seller performance and payment preferences.

\- Identify delivery delays and regional logistics challenges.

\- Understand the relationship between delivery performance and customer satisfaction.

\- Provide data-driven business recommendations.



\## Tools and Technologies



| Tool | Purpose |

|---|---|

| MySQL | Database management and business analysis |

| MySQL Workbench | SQL development and validation |

| Power BI Desktop | Interactive dashboard development |

| Power Query | Data transformation and preparation |

| DAX | KPI calculations and analytical measures |

| GitHub | Project documentation and portfolio presentation |



\## Dataset



Brazilian E-Commerce Public Dataset by Olist.



Source:

https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce



Analysis period: 2016–2018



The project uses eight relational tables:



| Table | Records |

|---|---:|

| Customers | 99,441 |

| Orders | 99,441 |

| Order Items | 112,650 |

| Products | 32,951 |

| Sellers | 3,095 |

| Order Payments | 103,886 |

| Order Reviews | 99,224 |

| Product Category Translation | 73 |



The original dataset files are not included in this

repository. Download the dataset directly from the

official Kaggle source provided above.



The Power BI report contains imported data and remains

subject to the original dataset license.





\## Project Workflow



1\. Business problem definition

2\. Dataset exploration

3\. MySQL database creation

4\. Data cleaning and quality validation

5\. SQL-based business analysis

6\. Database rebuild and reconciliation

7\. Power BI data integration

8\. Power Query transformation

9\. Data modeling and relationships

10\. DAX measure development

11\. Interactive dashboard development

12\. SQL and Power BI KPI reconciliation

13\. Dashboard functionality testing

14\. Business insights and recommendations



\## Key Performance Indicators



| KPI | Result |

|---|---:|

| Total Revenue | R$13,221,498.11 |

| Total Orders | 99,441 |

| Total Customers | 96,096 |

| Delivered Orders | 96,478 |

| Average Order Value | R$137.04 |

| Repeat Customer Rate | 3.00% |

| Cancellation Rate | 0.63% |

| Average Delivery Time | 12.56 days |

| Late Delivery Rate | 6.77% |

| Average Review Score | 4.09 / 5 |

| Active Sellers | 2,970 |

| Total Payment Value | R$16,008,872.12 |

| Positive Review Rate | 77.07% |

| Average Freight Charge | R$22.79 |

| August 2018 Monthly Sales Growth | -3.38% |



\## Power BI Dashboard



The interactive Power BI report consists of six analytical pages covering sales, customers, products, sellers, payments, logistics and customer satisfaction.



\### 1. Executive Overview



Provides an overall view of business performance, headline KPIs, monthly revenue trends, regional sales and delivery performance.



!\[Executive Overview](Dashboard%20Screenshots/01\_Executive\_Overview.png)



\### 2. Sales \& Product Analysis



Analyzes product category performance, monthly revenue comparisons, weekday sales and hourly purchasing patterns.



!\[Sales and Product Analysis](Dashboard%20Screenshots/02\_Sales\_and\_Product\_Analysis.png)



\### 3. Customer \& Geographic Analysis



Examines customer distribution, regional revenue, repeat purchasing and monthly active customers.



!\[Customer and Geographic Analysis](Dashboard%20Screenshots/03\_Customer\_and\_Geographic\_Analysis.png)



\### 4. Seller \& Payment Analysis



Evaluates seller performance, seller geography, payment methods and credit card installment behavior.



!\[Seller and Payment Analysis](Dashboard%20Screenshots/04\_Seller\_and\_Payment\_Analysis.png)



\### 5. Delivery \& Logistics Analysis



Analyzes delivery efficiency, late delivery rates, freight charges and regional logistics performance.



!\[Delivery and Logistics Analysis](Dashboard%20Screenshots/05\_Delivery\_and\_Logistics\_Analysis.png)



\### 6. Customer Satisfaction Analysis



Examines review score distributions, low-rated product categories, customer satisfaction trends and delivery performance.



!\[Customer Satisfaction Analysis](Dashboard%20Screenshots/06\_Customer\_Satisfaction\_Analysis.png)



\## Key Business Insights



\- The marketplace generated approximately R$13.22 million in delivered product revenue.

\- Only 3.00% of customers with delivered orders made multiple successfully delivered purchases during the observed period.

\- Approximately 93.23% of valid delivery comparisons were classified as early or on time.

\- Late deliveries were associated with substantially lower customer review scores.

\- Positive reviews accounted for 77.07% of all valid review records.

\- Health and beauty was the leading revenue-generating product category.

\- Credit cards were the dominant payment method.

\- August 2018 revenue declined by 3.38% compared with July 2018.



\## Business Recommendations



\- Develop customer retention and loyalty initiatives.

\- Improve delivery reliability in high-delay regions.

\- Investigate product categories associated with low customer ratings.

\- Optimize inventory and promotions for high-performing categories.

\- Support seller participation and geographic diversification.

\- Maintain a reliable payment and checkout experience.

\- Use historical purchasing patterns to guide marketing campaigns.



\## Data Validation and Quality Assurance



The project includes:



\- Source-to-database record count validation.

\- Primary key and uniqueness checks.

\- Data quality and business rule checks.

\- Database rebuild validation.

\- SQL and DAX KPI reconciliation.

\- Dashboard slicer and reset button testing.

\- Visual formatting and interaction checks.



The customer retention discrepancy identified during reconciliation was resolved by using customers with delivered orders as the consistent denominator.



\## Analytical Limitations



\- Revenue represents delivered product sales and excludes freight charges.

\- Payment value and product revenue represent different transaction scopes.

\- Customer retention is measured within the available historical observation period.

\- Product category review scores represent order-level reviews associated with products in those categories.

\- Recorded freight charges do not represent actual carrier operating costs.

\- Relationships between delivery performance and review scores indicate association rather than causation.

\- Business recommendations are proposed actions, not measured implementation outcomes.



\## Project Deliverables



\### Power BI Report



\- \[Interactive Power BI Dashboard](Power%20BI/Ecommerce\_Sales\_Analytics.pbix)

\- \[Dashboard Screenshots](Dashboard%20Screenshots/)



\### SQL Analysis



\- \[SQL Scripts](SQL/)

\- \[Final KPI Reconciliation](SQL/Final\_KPI\_Reconciliation.sql)



\### Business Insights



\- \[Executive Summary](Business\_Insights/01\_Executive\_Summary.pdf)

\- \[Business Insights and Recommendations](Business\_Insights/02\_Business\_Insights\_and\_Recommendations.pdf)

\- \[KPI Definitions](Business\_Insights/03\_KPI\_Definitions.pdf)



\### Project Documentation



\- \[Business Requirements Document](Documentation/Business%20Requirements%20Document.docx)

\- \[SQL Analysis Tracker](Documentation/Ecommerce\_SQL\_Analysis\_Tracker.xlsx)

\- \[Entity Relationship Diagram](Documentation/ER\_diagram\_updated.pdf)

\- \[Data Dictionary](Documentation/olist\_data\_dictionary\_updated.xlsx)

\- \[Data Profiling](Documentation/olist\_data\_profiling\_updated.xlsx)

\- \[Data Quality Report](Documentation/olist\_data\_quality\_report\_updated.xlsx)

\- \[Complete Project Documentation](Documentation/Project\_Documentation.pdf)

\- \[Validation and Testing Report](Documentation/Validation\_and\_Testing\_Report.pdf)

\- \[Project Setup Guide](Documentation/Project\_Setup\_Guide.pdf)



\### Dataset Source



\[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)





\## Important Setup Notes



\- The SQL database creation script contains local CSV file paths.

\- Update these paths according to your dataset location before executing the import statements.

\- Enable LOCAL INFILE in MySQL before importing the CSV files.

\- Configure your own MySQL connection credentials in Power BI Desktop before refreshing the report.

\- The original analysis was developed using a local MySQL database.





\## Skills Demonstrated



SQL | MySQL | Data Cleaning | Data Validation |

Exploratory Data Analysis | Power BI | Power Query |

DAX | Data Modeling | Business Analysis |

Data Visualization | KPI Development |

Business Reporting | Analytical Documentation



\## Dataset Attribution and License



This project uses the Brazilian E-Commerce Public

Dataset provided by Olist.



Original Dataset Owner: Olist



Source:

https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce



Dataset License:

Creative Commons Attribution-NonCommercial-ShareAlike

4.0 International (CC BY-NC-SA 4.0).



License URL:

https://creativecommons.org/licenses/by-nc-sa/4.0/



This project was developed for educational,

analytical and non-commercial portfolio purposes.



The original dataset has been cleaned, transformed

and analyzed using MySQL, Power Query, DAX and

Power BI.



Redistributed dataset files and adapted data,

including data embedded in the Power BI report,

remain subject to CC BY-NC-SA 4.0.



All credit for the original dataset belongs to Olist.

This project is independent and is not affiliated

with or endorsed by Olist.





\## Author



Devang Suman



Data Analytics Portfolio Project

