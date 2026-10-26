

**JRUN Application Development** 



[figure: image1 omitted - see docs/diagrams]

							     

	

FACULTY OF COMPUTING AND   
INFORMATION TECHNOLOGY

TUNKU ABDUL RAHMAN UNIVERSITY OF MANAGEMENT AND TECHNOLOGY  
KUALA LUMPUR

ACADEMIC YEAR  
2025/26

JRUN Application Development

A project report submitted to the   
Faculty of Computing and Information Technology    
in partial fulfillment of the requirement for the  
Bachelor in Software Engineering (Honours)

	

Faculty of Computing and Information Technology    
Tunku Abdul Rahman University of Management and Technology  
Kuala Lumpur

**Copyright by Tunku Abdul Rahman University of Management and Technology.**  
All rights reserved.  No part of this project documentation may be reproduced, stored in retrieval system, or transmitted in any form or by any means without prior permission of Tunku Abdul Rahman University of Management and Technology.

**Declaration**

The project submitted herewith is a result of my own efforts in totality and in every aspect of the project works.  All information that has been obtained from other sources had been fully acknowledged.  I understand that any plagiarism, cheating or collusion or any sorts constitutes a breach of TAR University  rules and regulations and would be subjected to disciplinary actions.

\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_

 
	

**Abstract**

JRun is a mobile-based running application developed to support the United Nations Sustainable Development Goal 3 (Good Health and Well-being) by encouraging individuals to maintain consistent physical activity through intelligent fitness monitoring and personalized performance analysis. 

Physical inactivity remains a major contributor to chronic diseases and poor mental health, while many existing fitness applications provide only basic activity tracking without offering meaningful insights, personalized predictions, or integrated event participation. To address these limitations, this project proposes JRun, an intelligent running companion that combines real-time GPS-based running tracking, event discovery, AI-powered running performance prediction, progress visualization, and gamification features such as leaderboards and weekly challenges. The application will be developed using Flutter and Dart as the cross-platform mobile development framework, with Firebase Cloud Firestore serving as the cloud database for real-time data storage and synchronization. Android location services will be utilized for accurate GPS tracking, while machine learning techniques will be applied to predict users' potential finishing times for 5 km and 10 km running events based on historical running data. 

The project follows the Agile software development methodology, allowing iterative development, continuous testing, and incremental feature improvement. Functional testing, usability testing, integration testing, and performance testing will be conducted to evaluate the system's reliability, accuracy, and user experience. 

The expected outcome is a scalable and user-friendly mobile application that enhances users' motivation to exercise through personalized insights and interactive features while promoting healthier lifestyles and supporting long-term physical well-being.

**Acknowledgement**

I would like to express my sincere gratitude to my supervisor, Thamarai A/P Subramaniam, for her guidance, advice, and continuous support throughout the development of this project. Her valuable feedback and encouragement have helped me to improve this project from the early planning stage until the completion of this report.

I would also like to thank the lecturers and staff of the Faculty of Computing and Information Technology, Tunku Abdul Rahman University of Management and Technology, for providing the knowledge, resources, and learning environment needed to complete this project.

Finally, I would like to thank my family and friends for their patience, encouragement, and support throughout my studies and during the development of JRun. Their support has motivated me to complete this Final Year Project successfully.

**Table of Contents**

**[1 Introduction	2](#introduction)**

[1.1 Objectives	2](#objectives)

[1.1.1 Develop a Mobile-Based Running Tracking System	2](#develop-a-mobile-based-running-tracking-system)

[1.1.2 Offer Progress Visualization and AI-Based Result Prediction	2](#offer-progress-visualization-and-ai-based-result-prediction)

[1.1.3 Improve User Motivation Through Event Discovery and Gamification	3](#improve-user-motivation-through-event-discovery-and-gamification)

[1.2 Problem Statement	3](#problem-statement)

[1.2.1 Lack of Personalized-Performance Analysis	3](#lack-of-personalized-performance-analysis)

[1.2.2 Limited Motivation and User Engagement	3](#limited-motivation-and-user-engagement)

[1.2.3 Lack of Integration Between Running Activities and Community Participation	4](#lack-of-integration-between-running-activities-and-community-participation)

[1.3 Project Background	5](#project-background)

[1.4 Project Scope	6](#project-scope)

[1.5 Project Contributions and Motivations	8](#project-contributions-and-motivations)

[1.6 Project Plan	9](#project-plan)

[1.7 Project Summary	11](#project-summary)

[**2 Literature Review	13**](#literature-review)

[2.1 Running Application Technology	13](#running-application-technology)

[2.2 Predictive Analytics in Fitness Applications	15](#predictive-analytics-in-fitness-applications)

[2.3 Machine Learning for Running Performance Prediction	16](#machine-learning-for-running-performance-prediction)

[2.3.1 Linear Regression	16](#linear-regression)

[2.3.2 Decision Tree Regression	17](#decision-tree-regression)

[2.3.3 Random Forest Regression	17](#random-forest-regression)

[2.3.4 Support Vector Regression	18](#support-vector-regression)

[2.3.5 Artificial Neutral Network	18](#artificial-neutral-network)

[2.3.6 Comparison of Machine Learning Algorithms	19](#comparison-of-machine-learning-algorithms)

[2.3.7 Justification for selecting linear Regression for JRun	19](#justification-for-selecting-linear-regression-for-jrun)

[2.4 Existing Running Tracking Solutions	21](#existing-running-tracking-solutions)

[2.4.1 Strava	21](#strava)

[2.4.2 Nike Run Club	22](#nike-run-club)

[2.4.3 Adidas Running	23](#adidas-running)

[2.4.4 Garmin Connect	24](#garmin-connect)

[2.4.5 Existing Solution Comparison	25](#existing-solution-comparison)

[2.5 Related Technologies	26](#related-technologies)

[2.5.1 Mobile Application Developement	26](#mobile-application-developement)

[2.5.2 Cloud Backend and Database	27](#cloud-backend-and-database)

[2.5.3 Machine Learning Integration	28](#machine-learning-integration)

[2.5.4 Data Visualization	29](#data-visualization)

[2.6 Research Gap	30](#research-gap)

[2.7 Feasibility Study	32](#feasibility-study)

[2.7.1 Economic Feasibility	32](#economic-feasibility)

[2.7.2 Technical Feasibility	32](#technical-feasibility)

[2.7.3 Operational Feasibility	34](#operational-feasibility)

[2.8 Chapter Summary	34](#chapter-summary)

[**3 Methodology and Requirements Analysis	36**](#methodology-and-requirements-analysis)

[3.1 Methodology	36](#methodology)

[3.1.1 Agile Development	36](#agile-development)

[3.1.2 Scrum Framework	37](#scrum-framework)

[3.2 Requirement Analysis	37](#requirement-analysis)

[3.2.1 Functional Requirements	38](#functional-requirements)

[3.2.2 Non-Functional Requirement	40](#non-functional-requirement)

[3.3 Machine Learning Development Process	41](#machine-learning-development-process)

[3.3.1 Data Collection	42](#data-collection)

[3.3.2 Data Preprocessing	42](#data-preprocessing)

[3.3.3 Feature Selection	44](#feature-selection)

[3.3.4 Linear Regression Model Development	44](#linear-regression-model-development)

[3.3.5 Model Evaluation	45](#model-evaluation)

[3.3.6 Integration with JRun	45](#integration-with-jrun)

[3.4 Chapter Summary	47](#chapter-summary-1)

[**4 System Design	49**](#system-design)

[4.1 Overall Use Case Diagram	49](#overall-use-case-diagram)

[4.2 Use Case Description	50](#use-case-description)

[4.2.1 User Management Module	50](#user-management-module)

[4.2.2 Running Tracking Module	56](#running-tracking-module)

[4.2.3 AI Performance Prediction Module	59](#ai-performance-prediction-module)

[4.2.4 Event Discovery Module	60](#event-discovery-module)

[4.2.5 Progress Visualization Module	63](#progress-visualization-module)

[4.3 Flow Chart Diagram	65](#flow-chart-diagram)

[4.3.1 User Management Module	65](#user-management-module-1)

[4.3.2 Running Tracking Module	70](#running-tracking-module-1)

[4.3.3 AI Performance Prediction Module	72](#ai-performance-prediction-module-1)

[4.3.4 Event Discovery Module	73](#event-discovery-module-1)

[4.3.5 Progress Visualization Module	75](#progress-visualization-module-1)

[4.4 Class Diagram	76](#class-diagram)

[4.5 Entity-Relationship-Diagram (ERD)	77](#entity-relationship-diagram-\(erd\))

[4.6 User Interface Mock Up	78](#user-interface-mock-up)

[4.6.1 User Management Module	78](#user-management-module-2)

[4.6.2 Running Tracking Module	80](#running-tracking-module-2)

[4.6.3 AI Performance Prediction Module	82](#ai-performance-prediction-module-2)

[4.6.4 Event Discovery Module	83](#event-discovery-module-2)

[4.6.5 Progress Visualization Module	85](#progress-visualization-module-2)

[4.7 System Architecture Design	86](#system-architecture-design)

[4.8 Key Algorithm and Processing Logic	88](#key-algorithm-and-processing-logic)

[4.8.1 Running Activity Tracking and Calculation	88](#running-activity-tracking-and-calculation)

[4.8.2 Progress Aggregation Logic	91](#progress-aggregation-logic)

[4.8.3 Local Performance Prediction Logic	91](#local-performance-prediction-logic)

[4.8.4 Event Discovery Logic	93](#event-discovery-logic)

[4.8.5 Weekly Leaderboard Calculation	94](#weekly-leaderboard-calculation)

[4.8.6 Offline Activity Persistence and Synchronisation	96](#offline-activity-persistence-and-synchronisation)

[4.9 Chapter Summary	97](#chapter-summary-2)

[References	99](#heading=)

Chapter 1

**Introduction**

1. # **Introduction** {#introduction}

This chapter introduces the proposed project, **JRun**, a mobile application developed to promote healthy lifestyles by encouraging regular running activities through intelligent fitness tracking and performance analysis. The chapter begins with the project background, which explains the motivation for developing the system and its relevance to Sustainable Development Goal 3 (Good Health and Well-being). It then presents the problem statement, highlighting the limitations of existing running applications and the need for a more intelligent and engaging solution. Next, the project objectives are outlined to define the intended goals of the system, followed by the project scope, which describes the key features and boundaries of the proposed application. Finally, the chapter concludes with the project plan and milestones, providing an overview of the development methodology and the schedule for completing the project throughout the Final Year Project duration. 

1. ## **Objectives** {#objectives}

   The JRun project is driven by three primary objectives that aim to promote healthy lifestyles through intelligent mobile technology. These objectives focus on improving running activity tracking, providing personalized performance analysis, and increasing user engagement through motivational features. Together, these objectives support the development of a comprehensive running application that aligns with Sustainable Development Goal 3 (Good Health and Well-being).

   1. ### **Develop a Mobile-Based Running Tracking System**  {#develop-a-mobile-based-running-tracking-system}

   The primary development goal of this project, JRun, is to build a mobile application that relies on GPS technology to accurately track users' running activities. The application can record real-time data including mileage, pace, duration, and route trajectories, helping users monitor their athletic performance and maintain regular running habits. This core framework serves as the foundation for the subsequent development of other intelligent functions.

      2. ### **Offer Progress Visualization and AI-Based Result Prediction** {#offer-progress-visualization-and-ai-based-result-prediction}

   The second goal involves using AI for analysis that is personalized. This means it can predict times for races like 5 km and 10 km runs. It bases this on what the user has done before. Users can also look at charts for their weekly and monthly runs. These show changes in how fast they go and how far they run. It feels like this helps track progress over time. The predictions seem useful but I am not totally sure how exact they end up being in practice. This part lets people check if training is working out. It seems good for setting goals that feel realistic. Decisions get easier with the data. The charts come up again when looking at pace improvements.

      3. ### **Improve User Motivation Through Event Discovery and Gamification** {#improve-user-motivation-through-event-discovery-and-gamification}

   The third goal is to get users more motivated so they stick with the app longer. It uses event discovery along with gamification to push that. People can search a map for runs nearby and sort by location or date which makes joining organized stuff easier than before. The app adds leaderboards too plus total distance tracking and weekly challenges. This part creates a competitive feel but still keeps things enjoyable I think. It seems like the goal is continuous participation and some healthy competition to promote staying active overall. Some of these features might overlap in how they work.

   2. ## **Problem Statement** {#problem-statement}

   JRun development was inspired by several issues analyzed in current existing fitness applications. Although these applications have become apparently popular, many users still struggle to maintain their consistent physical activity due to the boundary in current solutions. These problems have been identified. 

      1. ### **Lack of Personalized-Performance Analysis** {#lack-of-personalized-performance-analysis}

   Most existing running applications primarily provide basic tracking functions, such as recording running distance, pace, duration, and calories burned. While these features allow users to monitor their activities, they do not provide personalized insights that help users understand their running performance or predict future achievements. As a result, users often lack clear training goals and have difficulty evaluating their progress over time. Recent studies have shown that personalized mobile health applications, which provide adaptive feedback and tailored recommendations, are more effective in improving users' adherence to exercise plans and maintaining long-term engagement than applications that only offer basic tracking features (Sun et al., 2021). Therefore, there is a need for a system that not only records running data but also provides intelligent performance predictions and meaningful progress analysis. 

      2. ### **Limited Motivation and User Engagement** {#limited-motivation-and-user-engagement}

   Another real issue is that people tend to lose motivation after the initial excitement of using a fitness app wears off. A lot of apps are great at getting users to start moving, but keeping them coming back week after week is a whole different story. Most of the current tools don't offer much beyond basic tracking, so it's no surprise that users gradually drop off. Research shows that things like social features, friendly competition, and rewards for hitting milestones can make a big difference in sustaining physical activity (*Information & Management*, 2023). That's why adding gamification such as think leaderboards, weekly challenges, and achievement badges that could help keep runners engaged and motivated over the long haul. 

      3. ### **Lack of Integration Between Running Activities and Community Participation**  {#lack-of-integration-between-running-activities-and-community-participation}

   Most running applications currently focus on tracking individual exercise, but they offer very little support for helping users find and join organized running events. People often have to search for events through external websites or social media, which makes the experience inconvenient and disjointed. Because personal activity tracking and community participation are kept separate, users miss out on the motivational benefits that come from social interaction and friendly competition. If event discovery were integrated directly into a running tracking platform, users could easily find local events while keeping all their training records in one place. 

## 

3. ## **Project Background** {#project-background}

   Mobile technology has advanced rapidly in recent years, and smartphones have become an essential tool for supporting healthier lifestyles through a wide range of health and fitness applications. Running trackers have grown particularly popular, driven by increasing awareness that regular physical activity helps prevent chronic diseases. This growing use of digital fitness tools also contributes to the United Nations Sustainable Development Goal 3, which promotes healthy lives and wellbeing for people of all ages.

   Most running applications currently offer basic features such as GPS route tracking, distance measurement, pace calculation, and activity history. These tools have made it much easier for people to monitor their running and have encouraged many to adopt healthier habits. At the same time, advances in cloud computing, artificial intelligence, and data analytics have opened up new possibilities for building smarter fitness applications that can offer personalized recommendations and predictive insights based on a user's past activity.

   Even with these technological improvements, there is still significant room to enhance user engagement and provide more intelligent support for runners. Many existing apps focus mainly on recording data without making full use of that information to deliver meaningful analysis or tailored feedback. Features that encourage long term participation, such as community interaction and event discovery, are often handled separately or poorly integrated into a single platform. As a result, users frequently lose interest and stop using the app after an initial period of enthusiasm.

   To tackle these issues, this project proposes JRun, an intelligent mobile running application built with Flutter and Dart, using Firebase Cloud Firestore as the cloud database for storing and syncing user data. JRun combines real time GPS tracking, AI powered performance prediction, progress visualization, event discovery, and gamification elements like leaderboards and weekly challenges into one unified platform. By bringing together smart analytics and motivational features, JRun aims to encourage consistent physical activity, help users improve their running performance, and promote healthier lifestyles through an engaging, data driven mobile experience.

## 

4. ## **Project Scope** {#project-scope}

   *[figure: image2 omitted - see docs/diagrams]* 

*Figure 1.1 Structure chart showing functional module of Development of JRun Application Developement*

**1.4.1 User Management Module**

This module consists of basic functions of user authentication such as user registration and login. After a user has registered, they are allowed to manage their profile by uploading their avatar or their personal info (e.g. weight, height and health conditions. This module will store user information and their activity history.

**1.4.2 Running Tracking Module**

This module will in-charge of tracking distance in real-time GPS. By tracking the running distance, this module calculates the final distance and average pace for every single kilometer to get a reliable result. At the same time, the system will record the whole duration of activity once users start the tracking. Real-time GPS providing the assistance on showing the route mapping.

**1.4.3 AI Performance Prediction Module**

The system will implement AI prediction by analyzing historical running data. From these running data, the AI predictions are able to show potential personal best finishing time in different categories such as 5 kilometer and 10 kilometer. Then, the actual performance will be compared with predicted performance.

**1.4.4 Progress Visualization Module**

This module mainly collects and converts distance information gathered from monthly and weekly data into chart form to make the user easier to understand. A personal statistics dashboard features will also be provided, so users can review their current result in one shot. It also includes a weekly leaderboard as motivation for every runner.

**1.4.5 Event Discovery Module**

When users attempt to find running events nearby their location, this system provides features of viewing out all the available running events which can be filtered by locations and date. Once users are interested in certain running events, they can click to explore while the system will redirect them to an external event page for registration.

5. ## **Project Contributions and Motivations** {#project-contributions-and-motivations}

JRun is designed to make a meaningful contribution at multiple levels, benefiting individual users, society, and the broader field of mobile health technology. By combining real time running tracking, AI driven performance prediction, progress visualization and event discovery into a single platform, JRun encourages users to stay active and develop lasting exercise habits. These efforts also support the United Nations Sustainable Development Goal 3, which focuses on ensuring good health and wellbeing for people of all ages.

For individual users, JRun goes beyond what a typical running tracker offers by providing personalized insights into performance and progress. The AI powered prediction feature allows users to estimate their potential finishing times for 5 km and 10 km events based on their own historical data, helping them set achievable goals and track their improvement over time. Visual progress reports, including charts and statistics, make it easier for users to understand their training patterns, spot areas where they can improve, and stay motivated to keep going.

On a societal level, JRun helps encourage more people to take part in physical activities by making running more engaging and accessible. The event discovery feature lets users find nearby running events, which promotes community involvement and raises awareness of local fitness opportunities. In addition, gamification elements like leaderboards and weekly challenges introduce healthy competition and social interaction, both of which can motivate individuals to exercise more regularly and build stronger ties within the running community.

From an academic and technological standpoint, this project demonstrates how modern mobile technologies can be applied to real world health challenges. The use of Flutter, Firebase Cloud Firestore, GPS based location services, cloud computing, and artificial intelligence illustrates how data driven tools can be integrated into mobile applications to deliver personalized experiences while supporting broader digital health efforts. Future researchers and developers may also look to JRun as a reference point for building more advanced fitness applications, whether through improved machine learning models, integration with wearable devices, or expanded health monitoring features.

Ultimately, JRun is more than just a running tracker. It serves as a platform that promotes healthier lifestyles, fosters community engagement, and highlights the potential of intelligent mobile technologies to support long term public health and wellbeing.

6. ## **Project Plan** {#project-plan}

**1.6.1 Milestones Table**

*Table 1.1 Table of Milestone/schedule* 

| Date | Milestones |
| :---- | :---- |
| 07/04/2026 | Project Start |
| 10/04/2026 | Project Proposal Submission |
| 26/06/2026 | Project Introduction |
| 10/07/2026 | Project Background Research |
| 24/07/2026 | Method and Requirement Analysis |
| 14/08/2026 | System Design |
| 03/09/2026 | Project I Submission |
| 11/09/2026 | Initial System Review |
| 13/11/2026 | Preparation of Test Plan & System Review |
| 20/11/2026 | Final System Testing |
| 04/12/2026 | Submit Draft FYP Report |
| 11/12/2026 | Submit Final FYP Report |

**1.6.2 Milestones Diagram**

*[figure: image3 omitted - see docs/diagrams]* 

*Figure 1.2 Milestone Chart of Development of a Recycling Management System* 

**1.6.3 Gantt Chart**

**[figure: image4 omitted - see docs/diagrams]**

*Figure 1.3 Gantt Chart of Development of a Smart Recycling Management System* 

7. ## **Project Summary** {#project-summary}

This chapter has provided an overview of JRun, an intelligent mobile running application developed to encourage healthier lifestyles and support the United Nations Sustainable Development Goal 3, which focuses on good health and wellbeing. The chapter opened with the project background, discussing the growing role of mobile health technologies in promoting regular physical activity. It then identified the limitations of current running applications through a clear problem statement, establishing the need for a more intelligent and engaging running platform.

The project objectives and scope were also presented, defining the key goals, core functionalities, and boundaries of the proposed system. The target market and expected contributions were discussed, highlighting the potential benefits JRun offers to individual users, the running community, and society as a whole. The project's competitive advantages were explained by emphasizing its unique integration of AI powered performance prediction, progress visualization, and event discovery within a single unified platform.

Additionally, this chapter outlined the project development plan, covering the Agile software development methodology, key milestones, and a Gantt chart that provides a structured timeline for implementation and completion. Overall, this chapter establishes a solid foundation by defining the project's purpose, significance, objectives, and development strategy. The following chapter will review relevant literature, existing technologies, and related systems to inform the design and development of JRun.

Chapter 2

**Literature Review**

2. # **Literature Review** {#literature-review}

This chapter reviews past studies and technologies related to building the JRun app. The goal is to look at existing research, tools, and running apps that are relevant to this project, and to find gaps that show why a new system is needed. A good literature review gives a strong foundation for the project and helps guide the choice of technologies and methods used in development. 

1. ## **Running Application Technology** {#running-application-technology}

[figure: image5 omitted - see docs/diagrams][figure: image6 omitted - see docs/diagrams][figure: image7 omitted - see docs/diagrams]

*Figure 2.1 Examples of popular running applications*

The rapid advancement of mobile technologies and wearable devices has profoundly redefined the way individuals monitor and manage their physical activities. Running applications have become one of the most widely adopted categories of mobile health (mHealth) applications because they provide users with convenient tools for recording workouts, analysing performance, and maintaining exercise routines. These applications utilize smartphone sensors, Global Positioning System (GPS) technology, cloud computing, and data analytics to provide real-time information regarding users' running activities. According to the World Health Organization (WHO, 2021), digital health technologies play an increasingly important role in promoting healthier lifestyles and supporting preventive healthcare through continuous monitoring and individualized measures.

	Modern running applications generally provide several core features, including GPS-based route tracking, distance measurement, pace calculation, running duration, calorie estimation, and activity history. Applications such as Strava, Nike Run Club, Garmin Connect, and Adidas Running enable runners to track their workouts and visualize their running routes through interactive maps. These functions help users in evaluating their exercise performance and setting their personal fitness goals. Research has shown that self-monitoring through mobile fitness applications positively influences users' exercise behaviour and encourages greater participation in physical activities (Yang & Koenigstorfer, 2021). 

	Other than basic tracking functions, many modern running applications have introduced advanced features to improve user engagement. These include progress visualization through statistical charts, achievement badges, leaderboards, social sharing, personalized coaching, and community challenges. Such features encourage users to remain physically engaged by providing continuous feedback and creating a sense of competition among participants. According to Alnasser et al. (2022), gamification elements, including leaderboards and achievement systems, significantly improve users' motivation and long-term adherence to physical exercise. 

	Although these applications provide full-spectrum monitoring functions, many still focus primarily on recording historical activity data rather than offering predictive insights into future performance. Most commercial applications provide descriptive analytics, allowing users to review previous workouts, but only limited personalized prediction based on historical running behaviour. These limitations suggest that while existing running applications effectively support activity monitoring, opportunities remain to further enhance user experience through intelligent analytics, personalized performance prediction, and integrated event discovery. 

	Therefore, the development of JRun aims to extend the functionality of conventional running applications by integrating artificial intelligence-based performance prediction, progress visualization, event discovery, and gamification into a unified mobile platform. By combining these intelligent features, JRun seeks to provide users with a more comprehensive and personalized running experience while encouraging long-term engagement in physical activity. 

## 

2. ## **Predictive Analytics in Fitness Applications** {#predictive-analytics-in-fitness-applications}

   [figure: image8 omitted - see docs/diagrams]

   *Figure 2.2 shows the  general workflow of predictive analytics in fitness application*

Predictive analytics is a branch of data analytics that utilizes historical data, statistical techniques, and machine learning algorithms to estimate future outcomes and support decision-making. Unlike descriptive analytics, which focuses on summarizing past events, predictive analytics identifies patterns within historical data to forecast future performance or behaviour. Recently, predictive analytics has grown in significance within sports science and mobile health, as it facilitates tailored recommendations and evidence-based training plans for users (Davenport & Bean, 2023).

In fitness applications, predictive analytics is commonly applied to estimate athletic performance, monitor training progress, identify potential injury risks, and provide personalized exercise recommendations. Through the analysis of metrics like running distance, pace, heart rate, training frequency, and past performance data, predictive models can forecast future outcomes—such as projected finish times for particular race lengths. These predictions enable users to establish realistic training goals and make informed decisions regarding their exercise routines (Claudino, J. G., 2019).

Recent advances in wearable devices and cloud computing have further enhanced the application of predictive analytics in sports. Modern wearable sensors continuously collect physiological and movement-related data, which can be processed using predictive models to generate real-time feedback. According to Claudino, J. G. (2019), integrating predictive analytics into sports training allows athletes and recreational runners to better understand their performance trends while supporting evidence-based training decisions. Such intelligent analysis transforms traditional fitness applications from simple activity recorders into personalized digital coaching systems.

Despite its growing adoption in elite sports, predictive analytics remains relatively underutilized in consumer running applications. Most commercial running applications primarily provide descriptive statistics, such as total distance, average pace, and calories burned, while offering limited capability to predict future running performance based on users' historical data. Consequently, many runners receive only retrospective information rather than proactive guidance that can improve future training outcomes.

For JRun, predictive analytics serves as one of the core intelligent features of the proposed system. The application analyses users' historical running records to estimate potential finishing times for 5 km and 10 km races. These predictions provide users with personalized performance insights that assist them in planning training intensity, setting achievable goals, and continuously monitoring improvements over time. By incorporating predictive analytics into a mobile running application, JRun aims to deliver a more intelligent and personalized fitness experience compared to conventional running trackers.

3. ## **Machine Learning for Running Performance Prediction** {#machine-learning-for-running-performance-prediction}

Machine learning has become an important technology in sports analytics because it enables computers to identify patterns from historical training data and generate predictions that support athletes' performance improvement. In recent years, machine learning techniques have been increasingly applied in endurance sports to predict race completion time, estimate physiological performance, detect training trends, and assist runners in making data-driven training decisions (Imbach et al., 2022). Unlike conventional statistical methods that only summarize historical data, machine learning algorithms can establish predictive models that estimate future outcomes based on previous running records. 

1. ### **Linear Regression** {#linear-regression}

   Linear Regression is one of the most widely used supervised machine learning algorithms for predicting continuous numerical values. The algorithm models the relationship between one or more independent variables and a dependent variable by fitting a linear equation to historical data. In the context of running performance prediction, Linear Regression can estimate a runner's finishing time based on variables such as average pace, running distance, training frequency, average heart rate, and previous race performance.

   One of the major advantages of Linear Regression is its simplicity and interpretability. The prediction process is computationally efficient and produces coefficients that clearly indicate the influence of each feature on the predicted outcome. Because of its low computational cost, Linear Regression is suitable for mobile applications where prediction speed and resource consumption are important considerations. However, the algorithm assumes a linear relationship between variables, which may reduce prediction accuracy when complex nonlinear relationships exist within the dataset.

   Despite this limitation, numerous studies have successfully applied Linear Regression to estimate sports performance due to its robustness, efficiency, and ease of implementation, particularly when working with structured datasets (James et al., 2021).

   2. ### **Decision Tree Regression** {#decision-tree-regression}

   Decision Tree Regression is a supervised learning algorithm that predicts continuous values by recursively partitioning the dataset into smaller subsets based on feature values. Instead of fitting a mathematical equation, the algorithm constructs a tree-like structure in which each internal node represents a decision rule and each leaf node represents a predicted numerical value (Singh et al., 2022). 

   The primary advantage of Decision Tree Regression is its ability to model nonlinear relationships without requiring complex mathematical assumptions. It is also easy to interpret because the decision-making process can be visualized as a tree structure. However, decision trees are prone to overfitting, especially when trained using limited datasets, resulting in reduced prediction accuracy when applied to unseen data (Singh et al., 2022). Consequently, pruning techniques and parameter tuning are often required to improve model generalization.

      3. ### **Random Forest Regression** {#random-forest-regression}

   Random Forest Regression is an ensemble machine learning algorithm that combines multiple decision trees to improve prediction accuracy and reduce overfitting. During the training process, each decision tree is constructed using randomly selected subsets of training samples and input features. The final prediction is obtained by averaging the outputs of all individual trees, resulting in a more stable and robust regression model (Musolf et al., 2022). 

   Compared with a single Decision Tree Regression model, Random Forest generally achieves higher prediction accuracy and is less sensitive to noisy data because it reduces variance through ensemble learning. However, the algorithm requires greater computational resources, including higher memory usage and longer training time, since numerous decision trees must be generated and evaluated. These computational requirements may not be ideal for lightweight mobile applications where prediction speed and resource efficiency are important considerations (Musolf et al., 2022). 

      4. ### **Support Vector Regression** {#support-vector-regression}

   Support Vector Regression (SVR) is a supervised machine learning algorithm that extends the principles of Support Vector Machines to solve regression problems. Instead of minimizing prediction errors directly, SVR identifies an optimal regression function that keeps prediction errors within a predefined tolerance while maximizing the margin between the regression function and the training data. This characteristic enables SVR to perform well when modelling complex nonlinear relationships through the use of kernel functions. In addition, SVR has demonstrated strong predictive capability, particularly when working with relatively small or medium-sized datasets. However, its overall performance depends heavily on selecting appropriate kernel functions and tuning hyperparameters, making model development more computationally demanding than Linear Regression (Sifaou et al., 2021). 

      5. ### **Artificial Neutral Network** {#artificial-neutral-network}

   Artificial Neural Networks (ANNs) are machine learning models inspired by the structure of biological neurons and are capable of learning complex nonlinear relationships from large datasets. ANNs consist of interconnected layers of artificial neurons that automatically learn feature representations during the training process. Because of their ability to model highly complex relationships, neural networks have been widely adopted in applications such as image recognition, natural language processing, healthcare, and predictive analytics.

    Nevertheless, ANNs generally require large training datasets, considerable computational resources, and extensive parameter tuning to achieve high prediction accuracy. Furthermore, their prediction process is often difficult to interpret, making them less transparent than simpler regression models such as Linear Regression. These limitations may reduce their suitability for undergraduate projects with limited datasets and development time (Alzubaidi et al., 2021\)**.** 

### 

6. ### **Comparison of Machine Learning Algorithms**  {#comparison-of-machine-learning-algorithms}

   *Table 2.1 shows the comparison between different algorithms*

| Algorithm | Advantages | Disadvantages | Suitable for JRun |
| :---- | :---- | :---- | :---- |
| Linear Regression | Simple, fast, interpretable | Assumes linear advantages | ✓  |
| Decision Tree Regression | Easy to interpret, handles non-linear data | Can overfit | △  |
| Random Forest Regression | HIgh accuracy, robust | More computationally intensive | △  |
| Support Vector Regression | High efficiency on small datasets | Sensitive to parameter tuning | △  |
| Artificial Neural Network | Able to capture complex relationships | Requires large datasets and training time | ✗  |

   

   7. ### **Justification for selecting linear Regression for JRun** {#justification-for-selecting-linear-regression-for-jrun}

   A subset of artificial intelligence, machine learning allows computer systems to identify patterns in historical data and generate predictions without requiring explicit programming for each individual case.  Unlike traditional rule-based systems, machine learning algorithms continuously improve their predictive performance as more data become available. In recent years, machine learning has been widely adopted in healthcare, sports science, finance, and recommendation systems due to its ability to analyse large datasets and generate accurate predictions (Jordan & Mitchell, 2021).

   Within the field of sports analytics, machine learning has become an important tool for analysing athletes' performance, predicting competition outcomes, preventing injuries, and optimising training programmes. Running applications can utilize machine learning models to analyse historical running records, such as average pace, running distance, duration, elevation, and training frequency to estimate future race performance. In contrast to traditional statistical methods, machine learning algorithms are capable of detecting intricate interactions among numerous variables and delivering more individualized performance forecasts (Claudino et al., 2019).

   Supervised machine learning is more suitable to predict running performance because the algorithm learns from labelled historical data. During the training process, the model identifies the relationship between input variables, such as pace, distance, cadence, and previous race times, and the expected output, which may be the predicted finishing time of a future race. After training, the model can project future performance from new running data. This allows runners to assess their present fitness status and establish achievable training goals. 

   Several machine learning algorithms have been applied in sports prediction research, including Linear Regression, Decision Tree Regression, Random Forest Regression, Support Vector Regression (SVR), and Artificial Neural Networks (ANN). While complex models such as Random Forest and Neural Networks often achieve higher predictive accuracy, they generally require larger datasets, greater computational resources, and more extensive model tuning. However, Linear Regression offers a simpler and more interpretable approach, making it particularly suitable for small- to medium-sized datasets and educational software projects. Studies have shown that regression-based models remain effective for predicting endurance performance when relevant training variables are available (Imbach et al., 2022).

   For the JRun application, Linear Regression is proposed as the primary prediction model because it balances prediction accuracy, computational efficiency, and implementation simplicity. The model will analyse users' historical running data, including pace, distance, running duration, and previous race records, to estimate potential finishing times for 5 km and 10 km races. The predicted outcomes can help users define attainable targets, track their performance gains, and refine their training regimens using evidence-based guidance. Furthermore, the lightweight nature of Linear Regression makes it suitable for deployment within a mobile application environment, where computational efficiency and response time are important considerations.

   Overall, machine learning enhances the capability of running applications by transforming historical exercise records into actionable predictions. Rather than functioning solely as a running tracker, JRun aims to provide intelligent decision support that enables users to better understand their current performance level and future running potential.

## 

4. ## **Existing Running Tracking Solutions** {#existing-running-tracking-solutions}

Modern running applications have significantly improved the way individuals monitor their physical activities by integrating Global Positioning System (GPS) technology, cloud services, social networking, and performance analytics. Several popular commercial platforms now serve recreational and professional runners alike, offering full-featured tracking and fitness oversight. This section reviews four widely used running applications, namely Strava, Nike Run Club, Adidas Running, and Garmin Connect, to identify their strengths and limitations. The findings provide valuable insights for the development of JRun and help justify the features proposed in this project. 

1. ### **Strava** {#strava}

   [figure: image9 omitted - see docs/diagrams][figure: image10 omitted - see docs/diagrams]

   *Figure 2.3 Example interface of the Strava*

   Strava is one of the world's most popular fitness applications for runners and cyclists. It provides GPS-based activity tracking that records running distance, pace, elapsed time, elevation, and route information. The application also incorporates social networking features that allow users to share their activities, participate in community challenges, compare achievements through leaderboards, and interact with friends. According to Strava (2025), millions of users worldwide utilise the platform for both fitness tracking and social engagement.

   One of Strava's major strengths is its strong community ecosystem. Users are encouraged to participate in virtual competitions, monthly challenges, and local running communities, which significantly increase motivation and exercise adherence. In addition, Strava provides detailed statistical analysis and visualisation of users' running history through interactive charts and maps.

   Despite these advantages, Strava mainly focuses on analysing historical activities rather than predicting future performance. Although premium subscribers receive advanced training metrics, the application does not provide personalised machine learning-based predictions for future race completion times. Furthermore, event discovery is limited and depends largely on clubs and community-organised activities rather than an integrated event recommendation system.

   2. ### **Nike Run Club** {#nike-run-club}

   ### **[figure: image11 omitted - see docs/diagrams]**

   *Figure 2.4 Example interface of the Nike Run Club*

   

   Nike Run Club (NRC) is another widely used running application that emphasises personalised coaching and guided training programmes. The application records running distance, pace, speed, and duration while providing audio coaching from professional athletes and trainers. NRC also includes training plans designed for beginners and experienced runners preparing for race events.

   A major advantage of Nike Run Club is its coaching experience, which helps users maintain motivation through guided workouts and personalised training schedules. Achievement badges and milestone rewards further encourage continuous participation.

   However, Nike Run Club provides limited predictive analysis based on users' historical performance. While training plans are personalised, the application does not estimate future race finishing times using machine learning techniques. Additionally, its social interaction features are less comprehensive than those provided by Strava.

   ### 

      3. ### **Adidas Running** {#adidas-running}

   [figure: image12 omitted - see docs/diagrams][figure: image13 omitted - see docs/diagrams]

      *Figure 2.5 Example interface of the Adidas Running*

      

   Adidas Running, formerly known as Runtastic, provides comprehensive activity tracking for running, cycling, hiking, and walking. The application includes GPS tracking, route mapping, calorie estimation, heart rate monitoring, and goal-setting functions. It also supports social sharing and fitness challenges that encourage users to remain active.

   One of its strengths lies in its comprehensive fitness ecosystem, allowing users to monitor multiple exercise activities within a single platform. Progress visualisation through weekly and monthly reports enables users to evaluate improvements over time.

   Nevertheless, Adidas Running focuses primarily on descriptive analytics by presenting historical workout summaries instead of predictive analytics. The application also lacks integrated event discovery features that recommend nearby races or marathons based on users' locations.

   ### 

      4. ### **Garmin Connect** {#garmin-connect}

   ### **[figure: image14 omitted - see docs/diagrams][figure: image15 omitted - see docs/diagrams]**

         *Figure 2.6 Example interface of the Garmin Connect*

   ### 

   Garmin Connect is designed to complement Garmin wearable devices and provides advanced performance monitoring for athletes. Compared with other running applications, Garmin Connect offers more comprehensive physiological metrics, including VO₂ max estimation, recovery time, training load, cadence, and heart rate analysis. These features are particularly valuable for experienced runners seeking detailed performance insights.

   Garmin Connect's primary advantage is its integration with wearable devices, enabling highly accurate data collection and sophisticated training analysis. The platform also provides progress reports and supports structured training programmes.

   However, the application is highly dependent on Garmin hardware, limiting accessibility for users who do not own compatible wearable devices. Furthermore, while Garmin offers performance estimates through proprietary algorithms, it does not integrate event discovery or community-based engagement as comprehensively as some competing applications.

      5. ### **Existing Solution Comparison** {#existing-solution-comparison}

        *Table 2.2 shows the comparison between existing solutions and the proposed JRun system*

| Feature | Strava | Nike Run Club | Garmin Connect | Adidas Running | JRun |
| :---- | :---- | :---- | :---- | :---- | :---- |
| **GPS Running Tracking** | ✓  | ✓  | ✓  | ✓  | ✓  |
| **Route Mapping** | ✓  | ✓  | ✓  | ✓  | ✓  |
| **Progress Visualization** | ✓  | ✓  | ✓  | ✓  | ✓  |
| **AI Race Time Prediction** | ✓  | ✗  | ✗  | Limited | ✓  |
| **Event Discovery** | Limited | ✗  | ✗  | ✗  | ✓  |
| **Weekly Challenges** | ✓  | ✓  | ✓  | ✓  | ✓  |
| **Cloud Database Synchronization** | ✓  | ✓  | ✓  | ✓  | ✓  |
| **Leaderboard** | ✓  | Limited | ✓  | Limited  | ✓  |

5. ## **Related Technologies** {#related-technologies}

Developing JRun calls for weaving together several modern technologies to enable real-time tracking, cloud-based data handling, smart performance predictions, and interactive visual progress reports. The right technology choices are critical for ensuring scalability, maintainability, efficiency, and a seamless UX. This section reviews the main technologies adopted—mobile development, cloud/database services, ML integration, and visualization techniques. 

1. ### **Mobile Application Developement** {#mobile-application-developement}

   Flutter is an open-source Software Development Kit (SDK) developed by Google for building cross-platform applications. Unlike traditional frameworks that rely on native user interface components, Flutter renders its own interface using the Skia graphics engine, ensuring consistent performance and appearance across supported platforms. Flutter adopts a widget-based architecture, where every user interface component is represented as a reusable widget. This design approach improves code modularity, maintainability, and development efficiency (Google, 2025).

   Flutter also supports the **Hot Reload** feature, allowing developers to instantly observe code changes without recompiling the entire application. This capability significantly accelerates debugging and interface development. Furthermore, Flutter provides seamless integration with various Google services, including Firebase, Google Maps, and Android location services, making it particularly suitable for developing location-based fitness applications.

   A comparative study conducted by Kishore et al. (2022) evaluated Flutter and React Native in terms of performance and application stability. The study reported that Flutter demonstrated better rendering performance, smoother user interface responsiveness, and greater application stability due to its direct compilation into native machine code and the absence of a JavaScript bridge. These characteristics make Flutter particularly suitable for applications that require real-time updates and responsive user interactions, such as running activity tracking systems. Furthermore, Flutter's single codebase significantly reduces development complexity and maintenance effort while ensuring consistent functionality across different mobile platforms (Kishore et al., 2022). 

   The Dart programming language serves as the primary programming language for Flutter applications (Google, 2025). Dart is an object-oriented language that supports asynchronous programming, enabling efficient execution of multiple tasks such as GPS tracking, database synchronization, and user interface updates simultaneously. Its compilation into native machine code contributes to fast application performance and smooth user interactions.

   2. ### **Cloud Backend and Database** {#cloud-backend-and-database}

   Firebase is Google's Backend-as-a-Service (BaaS) platform that offers various cloud services specifically designed for mobile and web applications. Among its services, Cloud Firestore is a NoSQL document-oriented database that stores data in collections and documents rather than relational tables. This flexible data structure enables efficient storage of user profiles, running records, leaderboard information, and AI prediction results while supporting real-time synchronization across multiple devices (Google Firebase, 2025).

   One significant advantage of Cloud Firestore is its offline persistence capability. User data can be temporarily stored on the mobile device when Internet connectivity is unavailable and automatically synchronized with the cloud once the connection is restored. This feature is particularly beneficial for outdoor running activities where network coverage may be inconsistent.

   Firebase Authentication further enhances system security by providing user authentication through email-password login or Google Sign-In. Combined with Firebase Security Rules, the platform ensures that users can securely access only their own personal information and running history.

   Due to its scalability, ease of integration with Flutter, and comprehensive backend services, Firebase Cloud Firestore is selected as the cloud backend solution for JRun. The platform enables secure storage and synchronization of users' running activities, AI prediction records, weekly challenge results, and leaderboard information while reducing backend development complexity.

   

   ### 

   ### 

      3. ### **Machine Learning Integration** {#machine-learning-integration}

   

   Machine learning has become an important technology in sports analytics because it enables computers to identify complex patterns from historical training data and generate personalized predictions for athletes. Recent studies indicate that machine learning methods are increasingly applied to predict endurance performance, estimate physiological parameters, and support individualized training recommendations for endurance athletes (Boudry, F., Durand, F., Meric, H., & Mouakher, A., 2024\). These approaches allow sports applications to transform historical exercise records into actionable insights that improve training effectiveness and user engagement. 

   For JRun, machine learning is integrated to estimate users' finishing times for 5 km and 10 km races based on historical running records. The prediction process utilises input variables such as running distance, average pace, running duration, and previous race performance. Rather than merely displaying historical workout statistics, the application provides predictive insights that assist users in evaluating their current fitness level and establishing realistic training goals.

   Considering the scope of this project, **Linear Regression** is selected as the prediction algorithm due to its simplicity, computational efficiency, and interpretability. Compared with more complex algorithms such as Random Forest or Artificial Neural Networks, Linear Regression requires fewer computational resources and performs effectively for datasets with approximately linear relationships. These characteristics make it suitable for deployment within a mobile application developed using Flutter.

   The prediction model operates locally within the application after retrieving historical running data stored in Firebase Cloud Firestore. This approach eliminates the need for a dedicated backend prediction server while maintaining fast response times and reducing overall system complexity. The generated prediction results are then presented to users through an intuitive interface that supports continuous performance monitoring and informed training decisions.

   

### 

4. ### **Data Visualization** {#data-visualization}

   

   Data visualization is an important component of mobile health applications because it transforms complex performance data into intuitive graphical representations that facilitate users' understanding of their physical activities. Visual feedback enables users to identify exercise trends, compare historical performance, and monitor progress more effectively than numerical values alone. Research has shown that well-designed behavioral feedback visualizations improve users' comprehension of health information and support positive behavior change by providing meaningful performance feedback (Nie et al., 2021). Furthermore, personalized visual feedback has been found to enhance users' adherence to exercise plans by increasing motivation and encouraging continuous engagement with mobile health applications (Sun et al., 2021). Therefore, integrating interactive charts into JRun enables users to monitor their running progress more effectively while supporting long-term participation in physical activity. 

   JRun incorporates data visualization to present users' weekly and monthly running statistics through interactive charts. Information such as total distance covered, average pace, running frequency, and predicted race performance can be displayed in a clear and intuitive manner. These visual representations allow users to compare historical performance, identify trends, and assess the effectiveness of their training plans.

   To implement this functionality, Flutter supports several charting libraries, including **fl\_chart**, which enables the development of responsive and interactive charts. The integration of Flutter with Firebase Cloud Firestore further ensures that visualized data remain synchronized with users' latest running records

   

   ### 

6. ## **Research Gap** {#research-gap}

   A review of past studies and existing running apps shows that mobile fitness technology has come a long way, especially in GPS tracking, progress monitoring, and social features. Apps like Strava, Nike Run Club, Adidas Running, and Garmin Connect give users detailed run logs, route maps, progress charts, and game-like rewards to encourage activity. Recent research also shows that predictive analytics and machine learning can greatly improve personalized fitness advice by looking at past workout data and making useful performance predictions (Imbach et al., 2022). However, there are still some gaps that limit how effective current running apps can be.

   The first gap is that **most consumer running apps don't really offer personalized performance predictions**. Instead, they focus on descriptive analytics—showing users their past stats like distance, pace, time, and calories burned. While this helps users review what they've done, it doesn't help them predict future performance or set realistic goals. Research suggests that predictive analytics could turn past data into useful insights, but most fitness apps don't include this feature (Imbach et al., 2022). As a result, users mostly get a look back at their history rather than personalized guidance for future training.

The second gap is that **running tracking and event discovery are usually separate**. Most apps focus on recording workouts and social interaction, while race registration and event search are done through other websites or platforms. This forces runners to switch between multiple apps to find upcoming races or community events. Adding event discovery directly into a running app would make things more convenient and encourage more people to join organized runs.

Another gap is the limited use of smart data interpretation. While many apps show progress through charts and summaries, these mostly present past data without explaining what it means for future performance. Users often have to figure out their own progress without getting personalized tips or predictive feedback. Studies have shown that meaningful visual feedback and personalized information can help people stick with exercise and stay motivated over time (Sun et al., 2021). So, combining progress charts with smart performance predictions could give users more useful and actionable insights.

Finally, while features like leaderboards and achievement badges are common in fitness apps, they are often not connected to personalized performance analysis. Most apps reward users for completing activities rather than encouraging them through smart goal predictions or progress evaluations. This leaves room to combine motivation, predictive analytics, and personalized feedback into one unified running platform.

To address these gaps, the proposed JRun app brings together several complementary technologies in one mobile platform. Along with GPS tracking and progress visualization, JRun includes machine learning-based race time prediction, location-based event discovery, and gamification features like leaderboards and weekly challenges. By combining all these functions, the app aims to offer users a more complete, personalized, and engaging running experience—one that supports long-term physical activity and contributes to Sustainable Development Goal 3 (Good Health and Well-being).

 			*Table 2.2 shows the research gap analysis*

| Existing Systems | Identified Gap | Proposed Solution in JRun |
| :---- | :---- | :---- |
| Strava | Focuses on historical activity tracking with limited personalized prediction. | AI-based 5 km and 10 km finishing time prediction  |
| Nike Run Club | Provides coaching but lacks machine learning performance prediction  | Machine learning-based personalized performance analysis  |
| Adidas Running | Supports progress monitoring but lacks integrated event discovery  | Location-based event discovery using Google Maps  |
| Garmin Connect | Advanced physiological analysis but dependent on Garmin devices  | Smartphone-based intelligent running platform without dedicated wearable devices  |
| Previous studies | Predictive analytics has high potential but limited implementation in consumer running apps  | Integration of predictive analytics into a cross-platform mobile application  |

7. ## **Feasibility Study** {#feasibility-study}

A feasibility study is done to check if the proposed project can be built with the available resources, time, and technical skills. It looks at the project from different angles, including technology, operations, costs, timeline, and legal issues. Doing this study helps spot possible problems early and makes sure the project goals can be met. The feasibility analysis for JRun is covered in the sections below. 

1. ### **Economic Feasibility** {#economic-feasibility}

   The proposed project requires relatively low development cost because it primarily utilizes open-source software and cloud services that provide generous free usage tiers. Flutter, Dart, Android Studio, Visual Studio Code, and Firebase are freely available for educational and research purposes, eliminating software licensing expenses.

   The primary development requirements consist of a personal computer, an Android smartphone for testing, and Internet access. During development, Firebase's free Spark Plan is expected to provide sufficient cloud resources for storing user accounts, running records, and prediction data. Consequently, no dedicated server infrastructure or expensive hardware is required.

   2. ### **Technical Feasibility** {#technical-feasibility}

   The technical feasibility of JRun is considered high because the proposed technologies are mature, well-documented, and widely adopted in mobile application development. Flutter provides a cross-platform development environment that supports Android and iOS applications using a single codebase, thereby reducing development complexity and improving maintainability. Firebase Cloud Firestore offers scalable cloud storage, user authentication, and real-time database synchronization without requiring dedicated server management.

   The implementation of GPS-based running tracking can be achieved using Android's Fused Location Provider API, which provides accurate location information while optimizing battery consumption. The machine learning component utilizes Linear Regression, a lightweight supervised learning algorithm that is computationally efficient and suitable for mobile applications. Furthermore, Flutter supports numerous third-party packages for Google Maps integration, interactive charts, and Firebase connectivity, reducing implementation difficulty.

   ### 

      3. ### **Operational Feasibility** {#operational-feasibility}

   Operational feasibility evaluates whether the proposed system can be effectively used by its intended users. JRun is designed primarily for recreational runners, fitness enthusiasts, university students, and individuals who wish to improve their physical health through regular running activities.

   The application adopts a user-friendly mobile interface with intuitive navigation to minimize the learning curve for first-time users. Running activities can be recorded automatically through GPS tracking, while progress charts, AI-generated predictions, and weekly challenges provide meaningful feedback that encourages continuous participation. Event discovery further assists users in locating nearby running events without requiring multiple applications.

   As smartphones have become an integral part of daily life, the proposed mobile application can be conveniently accessed anytime and anywhere. Therefore, the operational feasibility of JRun is considered high because its intended users are already familiar with smartphone applications and digital fitness services.

   8. ## **Chapter Summary** {#chapter-summary}

This chapter presented a comprehensive literature review that established the theoretical and technological foundation for the development of JRun. It began by discussing the key features commonly found in modern running applications, followed by an examination of predictive analytics, machine learning algorithms, and behavioural analytics in the context of fitness and sports applications. Several machine learning algorithms, including Linear Regression, Decision Tree Regression, Random Forest Regression, Support Vector Regression, and Artificial Neural Networks, were reviewed and compared. Based on their characteristics, Linear Regression was selected as the most suitable algorithm for JRun due to its simplicity, interpretability, computational efficiency, and suitability for predicting running performance.

Furthermore, the chapter reviewed the technologies adopted for system development, including Flutter and Dart for cross-platform mobile application development, Firebase Cloud Firestore as the cloud backend and database, REST API integration, and data visualization techniques. Existing running applications were also compared to identify their strengths and limitations, leading to the identification of several research gaps that justify the need for JRun. Finally, a feasibility study demonstrated that the proposed project is technically, operationally, economically, schedule-wise, and legally feasible for implementation.

Chapter 3

**Methodology and Requirements Analysis**

3. # **Methodology and Requirements Analysis** {#methodology-and-requirements-analysis}

This chapter describes the research methodology adopted for the development of JRun. Since the project involves the design, implementation, testing, and continuous refinement of a mobile application, an Agile software development methodology is selected. Agile emphasizes iterative development, continuous user feedback, and incremental delivery of software functionalities. Compared with traditional software development approaches, Agile provides greater flexibility when requirements evolve during development and allows individual system modules to be developed and evaluated progressively.

1. ## **Methodology** {#methodology}

The Agile methodology is particularly suitable for JRun because the application consists of multiple functional modules, including GPS-based running tracking, machine learning-based performance prediction, event discovery, progress visualization, and leaderboard management. Each module can be implemented, tested, and improved independently before being integrated into the complete system.

1. ### **Agile Development** {#agile-development}

   Agile software development is an iterative and incremental software engineering methodology that focuses on delivering functional software through continuous collaboration, regular feedback, and adaptive planning. Unlike the traditional Waterfall model, which requires all project requirements to be finalized before implementation begins, Agile allows development activities to be divided into multiple short iterations (Dong et al., 2024). Each iteration produces a working version of the software that can be evaluated and improved based on stakeholder feedback.

   The Agile methodology consists of several core principles, including customer collaboration, rapid delivery of functional software, continuous improvement, and responsiveness to changing requirements. These principles enable development teams to identify issues early, reduce development risks, and continuously enhance software quality throughout the project lifecycle (Dong et al., 2024).

   For the JRun project, Agile is adopted because the proposed application consists of several independent modules that can be developed incrementally. Functionalities such as user authentication, running activity tracking, machine learning prediction, progress visualization, and event discovery are implemented in separate iterations before being integrated into the final system. This iterative approach facilitates continuous testing, reduces implementation risks, and enables improvements to be incorporated throughout the development process.

   2. ### **Scrum Framework** {#scrum-framework}

   To implement the Agile methodology effectively, this project adopts the Scrum framework. Scrum is one of the most widely used Agile frameworks and organizes software development into a series of short development cycles known as sprints (Sassa et al., 2023). Each sprint typically lasts between two and four weeks and focuses on completing a predefined set of functional requirements. At the end of every sprint, a working software increment is produced and evaluated before proceeding to the next iteration.

   The Scrum framework consists of several key activities, including Sprint Planning, Daily Scrum meetings, Sprint Review, and Sprint Retrospective. During Sprint Planning, development tasks are selected from the product backlog and scheduled for implementation. Daily Scrum meetings allow developers to monitor project progress and identify implementation challenges. Upon completion of each sprint, the developed functionalities are demonstrated during the Sprint Review, while the Sprint Retrospective identifies opportunities for improving the subsequent sprint (Sassa et al., 2023).

   For the development of JRun, the project modules are distributed across multiple sprints. Early sprints focus on establishing the application's core infrastructure, including user authentication and GPS-based running tracking. Subsequent sprints implement machine learning prediction, event discovery, leaderboard management, and progress visualization. The final sprint concentrates on system integration, comprehensive testing, bug fixing, and documentation. This iterative development strategy enables continuous evaluation and ensures that each module satisfies the project requirements before integration into the complete mobile application.

   2. ## **Requirement Analysis** {#requirement-analysis}

Requirement analysis is an essential phase in the software development process that identifies the functions and quality attributes required for the successful implementation of a software system. The purpose of requirement analysis is to clearly define what the system should accomplish and the constraints under which it should operate. Well-defined requirements help developers understand user expectations, reduce development risks, and ensure that the completed system satisfies its intended objectives.

The requirements for JRun are divided into two categories: functional requirements and non-functional requirements. Functional requirements describe the services and operations that the system must perform, whereas non-functional requirements specify the quality characteristics, performance, security, usability, and reliability that the system should achieve.

1. ### **Functional Requirements** {#functional-requirements}

   

*Table 3.1 shows the functional requirements of JRun*

| Module | Functional Requirement |
| :---- | :---- |
| User Management  | The system shall allow users to create a new account using email and password.  |
|  | The system shall allow runners to log into the application using their registered email and password.  |
|  | The system shall allow runners to reset their account password through email verification.  |
|  | The system shall allow users to edit personal information such as age, height, and weight.  |
| Running Tracking | The system shall allow runners to start, pause, resume, and end a running activity.  |
|  | The system shall record the runner’s GPS route during a running activity.  |
|  | The system shall calculate and display running distance, active duration, and average pace.  |
|  | The system shall save completed running activities in the runner’s running history.  |
|  | The system shall retain a completed activity locally when internet access is unavailable and synchronise it when connectivity is restored.  |
| AI Performance Prediction | The system shall predict the user's estimated 5 km and 10 km finishing time using the Linear Regression model.  |
|  | The system shall generate a prediction only when the runner has at least five valid completed running activities.  |
|  | The system shall inform the runner when insufficient activity records are available for prediction.  |
| Progress Visualization  | The system shall allow runners to view previous running activities and activity details.  |
|  | The system shall display personal running statistics based on completed activities.  |
|  | The system shall display weekly and monthly charts of distance, pace, and running frequency.  |
| Event Discovery | The system shall display an interactive Malaysia map for running-event discovery.  |
|  | The system shall allow runners to filter available events by date.  |
|  | The system shall allow runners to view event details and open the official external event website.  |
|  | The system shall allow runners to select a state and view events associated with the selected state.  |
| Leaderboard | The system shall rank runners according to their total completed running distance for the current week.  |
|  | The system shall display the runner’s weekly ranking and other eligible runners’ rankings.  |

### 

2. ### **Non-Functional Requirement** {#non-functional-requirement}

   

*Table 3.2 shows the non-functional requirements of JRun with different scope*

| Scope | Description | Non-Functional Requirement |
| :---- | :---- | :---- |
| Performance | Performance refers to the responsiveness and efficiency of the application during normal operation. Since JRun performs real-time GPS tracking, route calculation, cloud synchronization, and running performance prediction, the system must be able to process user requests with minimal delay. Running statistics such as distance, pace, and duration should be updated smoothly while the user is running. | Running statistics shall be updated in real time during a running session. Most user interactions shall respond within **2 seconds** under normal network conditions. Running performance prediction shall be generated within **3 seconds.**  |
| Security | Security is an essential requirement because JRun stores users' personal information and running history. The system must ensure that only authenticated users can access their own accounts and personal data. Firebase Authentication will be used to manage secure user login and account verification, while Cloud Firestore security rules will restrict unauthorized access to stored information.  | Only authenticated users shall access their personal data. User information shall be protected using Firebase Authentication. |
| Reliability | Reliability refers to the system's ability to operate consistently without failures. During a running session, GPS tracking and activity recording must function continuously to prevent the loss of important running data. In addition, running records should be synchronized accurately with the cloud database whenever an Internet connection is available. Reliable system operation ensures that users can trust the recorded running statistics and prediction results.  | Running activities shall be recorded accurately. The system shall minimize data loss during synchronization. Saved running records shall remain consistent in the database. |
| Usability | Usability measures how easily users can learn and operate the application. JRun targets runners with different levels of technical knowledge; therefore, the user interface should be simple, intuitive, and easy to navigate. Frequently used functions, such as starting a running session, viewing running history, checking predictions, and browsing nearby events, should be accessible with minimal user interaction. A user-friendly interface encourages long-term engagement with the application.  | The application shall provide a simple and intuitive interface. Cm,  Core functions shall be easily accessible. Navigation between system modules shall be clear and consistent. |

3. ## **Machine Learning Development Process** {#machine-learning-development-process}

The running performance prediction feature is one of the core functionalities of JRun. This feature aims to estimate a user's finishing time for 5 km and 10 km running events based on historical running performance. To achieve this objective, a supervised machine learning workflow is adopted, consisting of data collection, data preprocessing, feature selection, model development, model evaluation, and system integration. Such a workflow is widely adopted in machine learning applications to ensure that prediction models are trained using reliable and representative datasets (James et al., 2021). 

[figure: image16 omitted - see docs/diagrams]

*Figure 3.1 shows the general workflow of predictive analytics in JRun application*

1. ### **Data Collection** {#data-collection}

   The first stage involves collecting the data required to train the prediction model. The dataset will consist of historical running records obtained from publicly available running datasets, such as those available on Kaggle, as well as running data generated during application testing. Each record represents a completed running activity and contains several attributes related to running performance.

   The selected features include running distance, average pace, running duration, average speed, and running frequency. These variables have been chosen because they directly influence a runner's performance and can be easily obtained through the GPS tracking functionality implemented within JRun. The target variable of the model is the runner's estimated finishing time for either a 5 km or 10 km event.

   Collecting relevant and representative training data is important because the quality of the prediction model depends heavily on the quality and diversity of the available dataset.

   2. ### **Data Preprocessing** {#data-preprocessing}

   Before the machine learning model is trained, the collected dataset must undergo preprocessing to improve data quality and ensure consistency. Data preprocessing removes unnecessary or incorrect information that may negatively affect prediction accuracy.

   Several preprocessing techniques will be applied during this stage. Missing values will be identified and removed or replaced where appropriate. Duplicate records will also be eliminated to avoid bias during model training. Numerical features will be examined and, where necessary, normalized using Min-Max Scaling to improve model training performance. 

   Finally, the processed dataset will be divided into training and testing datasets using an 80:20 ratio (James et al., 2021). The training dataset will be used to construct the prediction model, while the testing dataset will be reserved for evaluating its performance.

   ### 

      3. ### **Feature Selection** {#feature-selection}

   Feature selection identifies the variables that have the greatest influence on running performance prediction. Selecting appropriate features improves prediction accuracy while reducing unnecessary computational complexity.

   Based on previous studies and the functional requirements of JRun, the following input variables are selected:

			*Table 3.3 shows the selected feature that will be implemented*

| Feature | Description |
| :---- | :---- |
| Distance | Total running distance  |
| Duration | Total running time  |
| Average Pace | Average time required to complete one kilometre  |
| Average Speed | Average running speed  |

4. ### **Linear Regression Model Development** {#linear-regression-model-development}

   After feature selection, the processed dataset will be used to train a Linear Regression model using the Scikit-learn machine learning library in Python. Linear Regression is widely applied for predicting continuous numerical values due to its computational efficiency and high interpretability (James et al., 2021). 

   During training, the algorithm learns the relationship between the selected running features and the corresponding finishing times. Once the model has been trained, it can estimate the finishing time of future running events based on a user's historical running performance.

   The trained model will be exported and integrated into the JRun mobile application. When users complete several running sessions, the application will automatically generate a predicted finishing time based on their latest running statistics.

   ### 

   5. ### **Model Evaluation** {#model-evaluation}

   To determine the effectiveness of the prediction model, several regression evaluation metrics will be used.

         *Table 3.4 shows several regression evaluation metrics that will be used within JRun*

| Metric | Purpose |
| :---- | :---- |
| MAE (Mean Absolute Error)  | Measures the average prediction error  |
| RMSE (Root Mean Square Error)  | Measures prediction accuracy while penalizing large errors  |
| R² Score  | Measures how well the regression model explains the variance in the dataset  |

   Lower MAE and RMSE values indicate higher prediction accuracy, whereas an R² value closer to 1.0 indicates that the model explains a larger proportion of the variance in running performance.

   The evaluation results will be analysed to determine whether the trained model is sufficiently accurate before deployment in the mobile application.

      6. ### **Integration with JRun** {#integration-with-jrun}

   Following successful model evaluation, the trained Linear Regression model will be integrated into the JRun mobile application. During normal application usage, running statistics collected by the GPS tracking module will be stored in Firebase Cloud Firestore. When users request a running performance prediction, the required running features will be retrieved and supplied to the trained prediction model.

   The model will estimate the user's finishing time for a 5 km or 10 km running event, and the prediction result will be displayed within the application alongside the user's running statistics. This integration enables users to monitor their current performance and understand their potential race outcomes based on historical running data (Google, 2025a; Google Firebase, 2025b).

 

## 

4. ## **Chapter Summary** {#chapter-summary-1}

This chapter presented the methodology and technical approach adopted for the development of JRun. It began by introducing the Agile development methodology, specifically the Scrum framework, which was selected due to its iterative development process, flexibility in accommodating requirement changes, and continuous stakeholder feedback throughout the project lifecycle. The chapter also discussed the system requirement analysis by identifying both the functional and non-functional requirements that define the expected behaviour and quality attributes of the proposed application.

Furthermore, the chapter described the predictive analytics workflow used to develop the running performance prediction feature. The workflow includes historical running data collection, data preprocessing, feature selection, Linear Regression model training, model evaluation using regression performance metrics, model export, and integration with the Flutter mobile application through Firebase services. This process ensures that the prediction model is developed systematically and can generate reliable estimates of users' 5 km and 10 km finishing times based on their historical running performance.

Overall, this chapter provides the methodological foundation for the implementation of JRun. The selected development methodology, system requirements, and machine learning workflow establish a clear roadmap for the system design, implementation, testing, and evaluation phases that will be presented in the following chapters.

Chapter 4

**System Design**

4. # **System Design** {#system-design}

This chapter presents the system design of JRun based on the requirements identified in the previous chapter. It describes the overall use case diagram, detailed use case descriptions, activity diagrams, data design, class design, user interface mock-ups, system architecture, and key processing logic. These designs provide a clear blueprint for the implementation of the JRun mobile application. 

1. ## **Overall Use Case Diagram** {#overall-use-case-diagram}

This section presents the overall use case diagram of JRun. The diagram identifies the main functions available to the Runner and shows the external components that support the system, including Firebase Authentication, Android Fused Location Provider, and the External Event Website. The use case diagram provides an overall view of how the runner interacts with the main functions of JRun.   
[figure: image17 omitted - see docs/diagrams] 

*Figure 4.1.1 shows the overall use case diagram of JRun Development Application*

2. ## **Use Case Description** {#use-case-description}

This section provides detailed descriptions for the main use cases of JRun. Each use case explains the actor involved, preconditions, main flow, alternative flow, and expected result. The descriptions help to define how the system should respond to different user actions and possible situations. 

1. ### **User Management Module** {#user-management-module}

   *Table 4.1 shows UC100 Reset Password Description*

| Use Case Name : UC100 Reset Password |  |
| :---- | :---- |
| Description: This use case allows a runner who has forgotten their password to request a password-reset link through their registered email address.  |  |
| Preconditions:  The runner has a registered JRun account and enters a valid registered email address.  |  |
| Postconditions Firebase Authentication sends a password-reset email to the runner. The runner can set a new password through the email link.  |  |
| **Basic Flow of activities:** |  |
| **Runner** | **System Response** |
| **1**. The runner opens the login screen.  **2**. The runner selects “Forgot Password”.  | **3\.** The system requests the registered email address.  |
|  |  |
|  |  |
|  |  |
| **4\.** The runner enters the email address.   | **5\.** The system validates the email address. **\[A1\] \[A2\] 6\.** The system sends a password-reset request to Firebase Authentication. **\[A3\] \[A4\] 7\.** Firebase Authentication sends a reset link to the runner’s email.  **8\.** The system displays a confirmation message.   |
|  |  |
|  |  |
| **A1: Invalid email format** If the runner enters an empty or incorrectly formatted email address, the system displays a validation message and requests a valid email address. **A2: Email does not match an account** The system should display a generic confirmation such as “If an account exists for this email, a reset link will be sent.” **A3: Network or Firebase failure** If the password-reset request cannot be sent, the system displays an error message and allows the runner to retry later. **A4: Runner cancels request** If the runner cancels the process, the system returns to the login screen without sending a reset request. |  |

   *Table 4.2 shows UC101 Manage User Profile Description*

| Use Case Name : UC101 Manage User Profile |  |
| ----- | ----- |
| Description: This use case allows a runner to view and update personal profile information, such as name, age, height, and weight.  |  |
| Preconditions:  The runner is logged in to JRun.  |  |
| Postconditions The updated profile information is saved and available for future use within the application.  |  |
| **Basic Flow of activities:** |  |
| **Runner** | **System Response** |
| **1\.** The runner opens the profile page.   | **2\.** The system displays the runner’s existing profile information. **\[A1\]**  |
|  |  |
|  |  |
|  |  |
| **3\.** The runner edits one or more profile fields.   |       **4**. The system validates the entered information. **\[A2\]**        |
| **5**. The runner selects the save option. **\[A4\]** |       **6**. The system saves the updated profile information. **\[A3\]**       **7**. The system displays a confirmation message. |
| **ALTERNATIVE FLOW** |  |
| **A1: Profile does not yet exist** If the runner logs in for the first time and no profile document exists, the system displays an empty profile form for completion. **A2: Invalid personal information** If age, height, or weight is missing or outside the valid range defined by JRun, the system highlights the affected field and prevents saving. **A3: Save failure** If Firestore cannot save the updated profile, the system retains the edited values on screen and allows the runner to retry. **A4: Runner discards changes** If the runner leaves the page without saving, the system asks whether to discard unsaved changes. |  |

   

   *Table 4.3 shows UC102 Register Account Description*

| Use Case Name : UC102 Register Account  |  |
| ----- | ----- |
| Preconditions:  This use case allows a new runner to create a JRun account using an email address and password.  |  |
| Postconditions The updated profile information is saved and available for future use within the application.  |  |
| **Basic Flow of activities:** |  |
| **Runner** | **System Response** |
|   | **1\.** The system displays the registration screen.  |
|  |  |
|  |  |
|  |  |
| **2\.** The runner enters the required information, including email address and password.  |       **3\.** The system validates the entered information. **\[A1\] \[A2\] \[A3\]**        |
| **4\.** The runner submits the registration form. **\[A5\]** |        **5\.** The system sends the registration request to Firebase Authentication.         **6\.** Firebase Authentication creates the user account. **\[A4\]        7\.** The system confirms that registration is successful.  |
| **ALTERNATIVE FLOW** |  |
| **A1: Invalid registration details** If required fields are empty, the email format is invalid, or the password does not meet the defined password requirements, the system displays a validation message. **A2: Password confirmation mismatch** If you include a Confirm Password field, the system prevents registration when both passwords do not match. **A3: Email already registered** If the email is already associated with an account, the system informs the runner and suggests logging in or resetting the password. **A4: Profile creation fails after account creation** If Firebase Authentication creates the account but the initial Firestore profile cannot be saved, the system must not create a second account. It should inform the runner that the account exists and allow the profile setup to be retried after login. **A5: Runner cancels registration** The system returns to the login screen without creating an account. |  |

*Table 4.4 shows UC103 Login Account Description*

| Use Case Name : UC103 Login Account |  |
| ----- | ----- |
| Description: This use case allows a registered runner to log in to JRun using their email address and password.  |  |
| Preconditions:  The runner has previously registered a JRun account.  |  |
| Postconditions The runner is authenticated and redirected to the main application dashboard.  |  |
| **Basic Flow of activities:** |  |
| **Runner** | **System Response** |
|   | **1\.** The system displays the login screen. |
|  |  |
|  |  |
|  |  |
|  **2\.** The runner enters their email address and password. **\[A4\] 4\.** The runner selects the login button.  |       **3\.** The system validates the entered information. **\[A1\]        5\.** The system sends the credentials to Firebase Authentication for verification. **\[A2\]        6\.** Firebase Authentication verifies the credentials**. \[A3\]        7\.** The system grants access and displays the dashboard.   |
| **ALTERNATIVE FLOW** |  |
| **A1: Required information missing** If the runner leaves the email or password field empty, the system displays a validation message. **A2: Invalid credentials** If the entered credentials are incorrect, the system displays a generic “Invalid email or password” message and allows another attempt. **A3: Authentication service unavailable** If network connectivity is unavailable or Firebase Authentication cannot be reached, the system informs the runner and does not grant access. **A4: Forgotten password** If the runner selects “Forgot Password,” the system invokes UC100 Reset Password. |  |

2. ### **Running Tracking Module** {#running-tracking-module}

   *Table 4.5 shows UC200 Record Running Activity*

| Use Case Name : UC200 Record Running Activity |  |
| ----- | ----- |
| Description: This use case allows a runner to record a running session, including route, distance, duration, and average pace.  |  |
| Preconditions:  The runner is logged in, grants location permission to JRun, and enables location services on the mobile device.  |  |
| Postconditions The completed running activity is saved in the runner’s running history.  |  |
| **Basic Flow of activities:** |  |
| **Runner** | **System Response** |
| **1\.** The runner opens the running-tracking screen.  **2**. The runner selects “Start Run”.  | **3\.** The system requests location updates from the Android Fused Location Provider.  **4**. The system records GPS coordinates and calculates distance, duration, and average pace. **\[A1\] 5**. The system displays the running progress to the runner.  |
|  |  |
|  |  |
|  |  |
| **6**. The runner selects “End Run”. **\[A2\]** |       **7\.** The system stops location tracking.        **8**. The system displays the running summary, including route, distance, duration, and average pace. **\[A4\]**       **9**. The system saves the running record to the runner’s history. **\[A5\]**  |
| **ALTERNATIVE FLOW** |  |
| **A1: Low-accuracy or unavailable GPS signal** If received location data is inaccurate or temporarily unavailable, the system warns the runner and avoids using unreliable points in distance calculation where possible. **A2: Pause and resume activity** If the runner selects Pause, the system pauses duration and route recording. \[A3\]  If the runner selects Resume, tracking continues from the current location. **A3: Runner ends activity** When the runner selects End Run, the system asks for confirmation before stopping tracking and saving the activity summary. **A4: Activity contains no meaningful route data** If the runner ends an activity before usable GPS data is obtained, the system should allow the runner to discard the session rather than save an inaccurate record. **A5: Record cannot be saved** If the runner ends an activity while internet connectivity is unavailable, the system saves the activity locally and marks it as pending synchronisation. When connectivity is restored, Cloud Firestore synchronises the activity record automatically.  |  |

*Table 4.6 shows UC201 Check Running History*

| Use Case Name : UC201 Check Running History |  |
| ----- | ----- |
| Description: This use case allows a runner to view previously saved running activities and their performance details.  |  |
| Preconditions:  The runner is logged in to JRun.  |  |
| Postconditions The runner can review historical running records and related performance information.   |  |
| **Basic Flow of activities:** |  |
| **Runner** | **System Response** |
| **1\.** The tourist opens the running-history page.   | **2\.** The system retrieves the runner’s saved activity records. **\[A1\] \[A2\] 3**. The system displays the running records in a list or chronological format.   |
|  |  |
|  |  |
|  |  |
| **4\.** The runner selects a record. **\[A3\]** |       **5\.** The system displays the selected activity’s details, such as date, distance, duration, average pace, and route where available.  |
| **ALTERNATIVE FLOW** |  |
| **A1: No running record exists** If the runner has never completed a saved activity, the system displays an empty-history message. **A2: History cannot be retrieved** If Firestore data retrieval fails, the system displays an error message and provides a retry option. **A3: Runner does not select a record** The runner may review the history list and return to the previous page without opening an individual activity. |  |

3. ### **AI Performance Prediction Module** {#ai-performance-prediction-module}

   *Table 4.7 shows UC300 Get Performance Prediction*

| Use Case Name : UC300 Get Performance Prediction |  |
| ----- | ----- |
| Description: This use case allows a runner to obtain predicted finishing times for 5 km and 10 km events based on historical running records.  |  |
| Preconditions:  The runner is logged in and has at least five completed running activities with valid distance, duration, and pace data.  |  |
| Postconditions The system displays the runner’s predicted 5 km and 10 km finishing times.  |  |
| **Basic Flow of activities:** |  |
| **Runner** | **System Response** |
| **1\.** The runner opens the performance-prediction page.   | **2\.** The system retrieves relevant historical running records. It invokes **UC201 Check Running History. \[A1\] \[A2\] \[A5\] 3**. The system analyses selected features, such as distance, duration, average pace, average speed, and running frequency where available. **\[A3\] 4**. The locally integrated Linear Regression model processes the data. **\[A4\[ 5**. The system calculates predicted finishing times for 5 km and 10 km.  **6**. The system displays the prediction results to the runner. |
|  |  |
|  |  |
|  |  |
| **ALTERNATIVE FLOW** |  |
| **A1: No running history exists** If the runner has no historical activities, the system informs them that prediction cannot yet be generated. **A2: Insufficient running data** If the runner has some history but not enough valid records for the selected prediction approach, the system requests more recorded activities. **A3: Invalid or incomplete activity data** If required input values, such as distance, duration, or pace, are missing or invalid, the system excludes the affected records from prediction processing. **A4: Model cannot be loaded or processed** If the local Linear Regression model coefficients are unavailable or an internal prediction error occurs, the system displays an error message and does not show an unreliable prediction. **A5: Running-history retrieval failure** If historical records cannot be retrieved, the system informs the runner and allows another attempt. |  |

   4. ### **Event Discovery Module** {#event-discovery-module}

      *Table 4.8 shows UC400 Discover Event Description*

| Use Case Name : UC400 Discover Event |  |
| ----- | ----- |
| Description: This use case allows a runner to discover available running events by selecting a state or location on JRun’s interactive Malaysia map.  |  |
| Preconditions:  The runner is logged in and event records are available in the system.  |  |
| Postconditions The system displays running events associated with the selected state or location.  |  |
| **Basic Flow of activities:** |  |
| **Runner** | **System Response** |
| **1\.** The runner opens the event-discovery page.  | **2\.** The system displays an interactive Malaysia map.  |
|  |  |
|  |  |
|  |  |
| **3\.** The runner selects a state or location on the map. **\[A1\] \[A5\]** |       **4\.** The system retrieves event records associated with the selected location. **\[A2\] \[A3\] \[A4\]**       **5**. The system displays the available running events.  |
|        **7**. The runner selects an event to view more information.   | **11  8\.** The system invokes **UC401 Get Event Details.       9\.** Use Case Ends. |
| **ALTERNATIVE FLOW** |  |
| **A1: Optional date filter applied** After selecting a Malaysia state, the runner may select a date filter. The system then displays only events matching both the state and date. **A2: No event exists for selected state** If no event is available for the selected location, the system displays a no-events-found message. **A3: No event matches selected date** If a date filter removes all events, the system informs the runner and allows them to change or clear the date filter. **A4: Event data cannot be retrieved** If Firestore cannot retrieve event information, the system displays an error message and provides a retry option. **A5: Runner changes selected state** If the runner selects a different state, the system clears the previous event list and retrieves events for the new state. |  |

      

      *Table 4.9 shows UC401 Get Event Details Description*

| Use Case Name : UC401 Get Event Details |  |
| ----- | ----- |
| Description: This use case allows a runner to view details of a selected running event and access its official external event page. JRun does not manage event registration or payment.  |  |
| Preconditions:  The runner has completed or is currently performing at the **UC400 Discover Event** and has selected an available event.   |  |
| Postconditions The runner views the event information and may be redirected to the official external event website for registration.  |  |
| **Basic Flow of activities:** |  |
| **Runner** | **System Response** |
| **1\.** The tourist selects an event from the displayed event list.   | **2\.** The system displays available event details, such as event name, date, location, category, and official event link.   |
|  |  |
|  |  |
|  |  |
| **3\.** The runner selects the option to open the official event page.  |       **4\.** The system redirects the runner to the External Event Website. **\[A1\] \[A2\] \[A3\]**       **5**. The external website handles any registration process.  |
| **ALTERNATIVE FLOW** |  |
| **A1: Official link is unavailable** If the event has no valid official URL, the system displays event information but informs the runner that the official page is unavailable. **A2: External website cannot be opened** If the device cannot launch the browser or the external page cannot be reached, the system displays an error message. **A3: Event becomes unavailable or cancelled** If the event status is cancelled, closed, or removed, the system displays the updated status and does not direct the runner to registration. |  |

   ### 

      5. ### **Progress Visualization Module** {#progress-visualization-module}

      *Table 4.10 shows UC500 View Leaderboard*

| Use Case Name : UC500 View Leaderboard |  |
| ----- | ----- |
| Description: This use case allows a runner to view weekly rankings based on the total running distance recorded by JRun users.  |  |
| Preconditions:  The runner is logged in to JRun.  |  |
| Postconditions The runner can view their ranking and compare their weekly distance with other runners.  |  |
| **Basic Flow of activities:** |  |
| **Runner** | **System Response** |
| **1\.** The runner opens the leaderboard page.   | **2\.** The system retrieves runners’ weekly accumulated distance records. **\[A1\]  3**. The system ranks runners according to total weekly distance. **\[A2\] \[A3\] 4**. The system displays the leaderboard, including the runner’s own ranking where available. **\[A4\] \[A5\]** |
|  |  |
|  |  |
|  |  |
|  **5**. The runner reviews the ranking results.   |        |
| **ALTERNATIVE FLOW** |  |
| **A1: No leaderboard data exists** If no runner has recorded distance for the current week, the system displays a no-ranking-data message. **A2: Runner has no ranking** If the leaderboard exists but the current runner has not recorded any eligible activity, the system displays the leaderboard and indicates that the runner is not ranked. **A3: Tied total distance** If two or more runners have the same weekly total distance, the system should assign the same rank to them. For example: Rank 1, Rank 2, Rank 2, Rank 4\. **A4: Leaderboard retrieval fails** If ranking data cannot be retrieved, the system displays an error message and allows the runner to retry. **A5: New week begins** When a new weekly period starts, the system displays a new leaderboard period with ranking values based only on activities in that week. |  |

## 

3. ## **Flow Chart Diagram** {#flow-chart-diagram}

This section presents the activity diagrams for the main use cases of JRun. The activity diagrams show the sequence of actions performed by the runner, JRun system, and related external components. They also show decision points and alternative flows that may occur during each process. 

1. ### **User Management Module** {#user-management-module-1}

[figure: image18 omitted - see docs/diagrams]

*Figure 4.2.1 shows the flowchart diagram of UC100 Reset Password*

*[figure: image19 omitted - see docs/diagrams]*       

  *Figure 4.2.2 shows the flowchart diagram of UC101 Manage User Profile*

[figure: image20 omitted - see docs/diagrams]  
*Figure 4.2.3 shows the flowchart diagram of UC102 Register Account*

*[figure: image21 omitted - see docs/diagrams]*

*Figure 4.2.4 shows the flowchart diagram of UC103 Login Account*

2. ### **Running Tracking Module** {#running-tracking-module-1}

   *[figure: image22 omitted - see docs/diagrams]*

          *Figure 4.2.5 shows the flowchart diagram of UC200 Record Running Activity*

   *[figure: image23 omitted - see docs/diagrams]*

   *Figure 4.2.6 shows the flowchart diagram of UC201 Check Running History*

 

   3. ### **AI Performance Prediction Module** {#ai-performance-prediction-module-1}

   *[figure: image24 omitted - see docs/diagrams]*

   *Figure 4.2.7 shows the flowchart diagram of UC300 Get Performance Prediction*

      4. ### **Event Discovery Module** {#event-discovery-module-1}

   *[figure: image25 omitted - see docs/diagrams]*

   *Figure 4.2.8 shows the flowchart diagram of UC400 Discover Event*

***[figure: image26 omitted - see docs/diagrams]***

*Figure 4.2.9 shows the flowchart diagram of UC401 Get Event Details*

5. ### **Progress Visualization Module** {#progress-visualization-module-1}

   

   *[figure: image27 omitted - see docs/diagrams]*

   *Figure 4.2.10 shows the flowchart diagram of UC500 Leaderboard*

   4. ## **Class Diagram** {#class-diagram}

This section presents the class diagram for JRun. The class diagram shows the main classes, attributes, methods, and relationships used in the application. It includes model classes, ViewModels, repositories, and services based on the MVVM architecture adopted by JRun. 

[figure: image28 omitted - see docs/diagrams]  
 		*Figure 4.3.1 shows the class diagram design of JRun Application Development* 

## 

5. ## **Entity-Relationship-Diagram (ERD)** {#entity-relationship-diagram-(erd)}

This section presents the Entity-Relationship Diagram (ERD) for JRun. The ERD identifies the main data entities, their attributes, and the relationships between them, including user profiles, running activities, route points, running events, and leaderboard entries. Although Cloud Firestore is a NoSQL database, the ERD is used as a logical data model to ensure that the data structure is clearly defined before implementation.   
[figure: image29 omitted - see docs/diagrams]  
*Figure 4.4.1 shows the entity-relationship diagram design of JRun Application Development*

## 

6. ## **User Interface Mock Up** {#user-interface-mock-up}

This section presents the user interface mock-ups for JRun. The mock-ups show the proposed layout and navigation of the main application screens before implementation. They help to ensure that the system interface is simple, consistent, and suitable for runners with different levels of technical experience. 

1. ### **User Management Module** {#user-management-module-2}

[figure: image30 omitted - see docs/diagrams]                                     [figure: image31 omitted - see docs/diagrams]  
    *Figure 4.5.1 shows login page			        Figure 4.5.2 shows registration page*  
[figure: image32 omitted - see docs/diagrams]                                                       [figure: image33 omitted - see docs/diagrams]  
 *Figure 4.5.3 shows reset password page			       Figure 4.5.4 shows home page*

### 

2. ### **Running Tracking Module** {#running-tracking-module-2}

[figure: image34 omitted - see docs/diagrams]                                            [figure: image35 omitted - see docs/diagrams]  
 *Figure 4.5.5 shows pre-run page			 Figure 4.5.6 shows page during running*

[figure: image36 omitted - see docs/diagrams] 		 [figure: image37 omitted - see docs/diagrams]  
 *Figure 4.5.7 shows activity history list*            		  *Figure 4.5.8 shows activity details page*	

### 

3. ### **AI Performance Prediction Module** {#ai-performance-prediction-module-2}

     
[figure: image38 omitted - see docs/diagrams]  
 *Figure 4.5.9 shows performance prediction page*       
                 

4. ### **Event Discovery Module** {#event-discovery-module-2}

[figure: image39 omitted - see docs/diagrams]                  [figure: image40 omitted - see docs/diagrams]  
 *Figure 4.5.10 shows event discovery page	        Figure 4.5.11 shows result of no existing events*

##             **[figure: image41 omitted - see docs/diagrams]**

		*Figure 4.5.12 shows event list page*

## 

## 

5. ### **Progress Visualization Module** {#progress-visualization-module-2}

## **[figure: image42 omitted - see docs/diagrams]**

*Figure 4.5.13 shows leaderboard page*

## 

7. ## **System Architecture Design** {#system-architecture-design}

[figure: image43 omitted - see docs/diagrams]   
*Figure 4.6.1 shows architecture design of JRun Application Development*

Figure 4.6.1 illustrates the system architecture of JRun, which adopts the Model–View–ViewModel (MVVM) architectural pattern. The architecture separates the user interface, application logic, data models, and external service communication to improve maintainability, testability, and code organisation.

The runner interacts with the Flutter application through the View layer, which consists of screens for authentication, profile management, running tracking, history, performance prediction, progress visualisation, event discovery, and leaderboard viewing. The View layer is responsible only for presenting information and receiving user input. It does not directly access Firebase, GPS services, or the machine-learning model.

The ViewModel layer manages the presentation logic and screen state. For example, RunningViewModel coordinates the process of starting, pausing, resuming, and ending a running activity, while PredictionViewModel verifies that the runner has at least five valid completed activities before requesting a prediction. ViewModels communicate with repositories and services to retrieve, process, and update data.

The Model layer represents the main data structures used by JRun, including UserProfile, RunningActivity, RoutePoint, RunningEvent, WeeklyLeaderboard, and LeaderboardEntry. These models ensure that data retrieved from Firestore or generated by the application is represented consistently throughout the system.

The Repository and Service layer manages data access and technical operations. Repositories handle communication with Firebase Authentication and Cloud Firestore. Firebase Authentication manages account registration, login, and password reset, while Cloud Firestore stores user profiles, running activities, route points, event records, and weekly leaderboard information. Firestore also supports offline data persistence, allowing a completed running activity to be retained locally and synchronised when an internet connection becomes available.

For running tracking, LocationTrackingService communicates with the Android Fused Location Provider to obtain GPS location updates. These updates are used to calculate route points, distance, duration, and average pace. PredictionService retrieves valid historical running records and performs 5 km and 10 km finishing-time prediction locally using the trained Linear Regression model. Therefore, JRun does not require a REST API, external prediction server, or Firebase Cloud Function.

For event discovery, EventRepository retrieves running event records associated with the runner’s selected Malaysia state from Cloud Firestore. When the runner selects an event, JRun opens the official external event website. Event registration and payment remain outside the responsibility of JRun.

## 

8. ## **Key Algorithm and Processing Logic** {#key-algorithm-and-processing-logic}

This section explains the main calculations and processing logic used in JRun. These processes support the core functions of the application, including running activity tracking, progress visualisation, performance prediction, event discovery, leaderboard ranking, and offline activity synchronisation. The algorithms are implemented in the Flutter mobile application together with Firebase Authentication, Cloud Firestore, and the Android Fused Location Provider. 

1. ### **Running Activity Tracking and Calculation** {#running-activity-tracking-and-calculation}

During a running session, JRun receives GPS location updates from the Android Fused Location Provider. Each accepted location update is stored as a route point containing latitude, longitude, timestamp, and location accuracy. Location points with invalid coordinates, duplicated timestamps, or poor accuracy are ignored to reduce the effect of inaccurate GPS readings.

The total running distance is calculated by adding the distance between each pair of accepted route points. The Haversine formula is used to calculate the geographical distance between two latitude and longitude coordinates.

| [figure: image44 omitted - see docs/diagrams] |
| :---- |

Where d represents the distance between two route points, R represents the Earth’s radius, (φ) represents latitude in radians, and (λ) represents longitude in radians. The total running distance is obtained by adding the distance calculated between all consecutive accepted route points.

The activity duration is calculated from the time the runner starts the activity until the activity ends. Any time spent when the activity is paused is excluded from the final active duration. Average pace is calculated in seconds per kilometre using the following formula:

| Average Pace \= Active Duration in Seconds / Total Distance in Kilometres  |
| :---- |

When the runner ends the activity, JRun checks whether the activity contains valid distance and duration data. If the activity is valid, it is saved as a completed running record together with the route points, total distance, duration, average pace, and completion time. 

**Algorithm 1: Running Activity Processing**

| START Set activity status to Running Request location updates from Fused Location Provider WHILE activity status is Running     Receive current location point     IF location point is valid and accurate enough THEN         IF a previous accepted point exists THEN             Calculate distance from previous point to current point             Add calculated distance to total distance         END IF         Save current point as the latest accepted route point         Calculate active duration excluding paused time         IF total distance is greater than zero THEN             Calculate average pace         END IF         Update running tracking screen     END IF END WHILE IF runner pauses activity THEN     Stop distance and active-duration updates END IF IF runner resumes activity THEN     Continue location updates END IF IF runner ends activity THEN     Validate distance and duration     Save valid activity as Completed END IF END |
| :---- |

### 

2. ### **Progress Aggregation Logic** {#progress-aggregation-logic}

JRun provides weekly and monthly progress visualisations by retrieving completed running activities within the selected period. The system calculates the total distance, running frequency, total active duration, and overall average pace.

Running frequency is calculated by counting the number of completed running activities within the selected period. The overall average pace is calculated by dividing the total duration by the total distance. This method is more accurate than simply averaging the pace of each running activity because longer activities contribute more to the final pace value.

| Period Distance \= Sum(Activity Distance) Running Frequency \= n Overall Pace \= Sum(Active Duration) / Sum(Activity Distance) |
| :---- |

The calculated values are then displayed using the Flutter chart library. This allows runners to view weekly and monthly distance trends, pace improvement, and running frequency.

3. ### **Local Performance Prediction Logic** {#local-performance-prediction-logic}

JRun provides estimated finishing times for 5 km and 10 km running events using a Linear Regression model. Before the system generates a prediction, it retrieves the runner’s completed running history and checks whether at least five valid completed activities are available. A valid running activity must contain distance, duration, and average pace data.

If the runner has fewer than five valid completed activities, JRun will not generate a prediction. Instead, the application displays a message informing the runner that more completed activities are required. This condition helps ensure that the prediction is generated using sufficient historical running data.

The prediction input features must be the same as the features used during model training. Based on the final dataset and model evaluation, the features may include historical distance, duration, average pace, average speed, and running frequency. The model output is the estimated finishing time for the selected 5 km or 10 km distance.

The Linear Regression prediction is calculated locally in Flutter using the exported coefficients from the trained model.

| y\_hat \= beta\_0 \+ beta\_1 \* x\_1 \+ beta\_2 \* x\_2 \+ ... \+ beta\_n \* x\_n |
| :---- |

Where (y\_hat) represents the predicted finishing time, (beta\_0) represents the intercept, (beta\_n) represents the learned coefficient values, and (x\_n) represents the selected input features.

The prediction process does not require a REST API, Firebase Cloud Function, or external machine-learning server. The prediction result is displayed as an estimate and should not be treated as a guaranteed race result. During model development, the actual finishing time being predicted must not be used as an input feature for the same prediction because this may cause data leakage.

**Algorithm 2: Performance Prediction**

| START Retrieve completed running activities for current runner Remove incomplete or invalid activities IF number of valid activities is less than 5 THEN     Display message: "At least 5 completed runs are required"     END END IF Prepare feature values using the same method as model training Select prediction target: 5 km or 10 km Load matching Linear Regression coefficients Calculate predicted finishing time locally Convert predicted seconds into readable time format Display predicted result as an estimate END |
| :---- |

### 

4. ### **Event Discovery Logic** {#event-discovery-logic}

The event discovery module uses an interactive Malaysia map as the main interface for selecting running events. The runner selects a state from the map and may apply an optional date filter. JRun then retrieves event records associated with the selected state from Cloud Firestore.

If matching events are available, the system displays the event list. When the runner selects an event, JRun displays the event details and allows the runner to open the official external event website. The application does not manage event registration, payment, or ticketing activities.

**Algorithm 3: Event Discovery**

| START Display interactive Malaysia map Runner selects a state Runner optionally selects a date filter Retrieve events matching selected state and date filter IF matching events exist THEN     Display event list     Runner selects an event     Display event details     Open official external event page when requested ELSE     Display "No events found" message END IF END |
| :---- |

### 

5. ### **Weekly Leaderboard Calculation** {#weekly-leaderboard-calculation}

The leaderboard ranks runners according to their total completed running distance within the current week. The weekly period starts on Monday at 00:00 and ends on Sunday at 23:59 based on Malaysian local time. Only completed activities that have been successfully synchronised to Cloud Firestore are included in the shared leaderboard calculation.

For each runner, JRun adds the distance from all completed activities within the selected weekly period. The runners are then arranged in descending order based on their total running distance. If two or more runners have the same total distance, they share the same rank using competition ranking. For example, runners ranked first, second, second, and fourth receive ranks 1, 2, 2, and 4 respectively.

| Weekly Distance\_user \= Sum(Completed Activity Distance) |
| :---- |

**Algorithm 4: Weekly Leaderboard Ranking**

| START Determine current weekly period Retrieve synchronised completed activities for the weekly period Group activities by runner Calculate total weekly distance for each runner Sort runners by total weekly distance in descending order Set previous distance to null Set current rank to 0 FOR each runner in sorted list     IF runner distance is different from previous distance THEN         Set current rank based on runner position     END IF     Assign current rank to runner     Set previous distance to runner distance END FOR Display ranked leaderboard entries END |
| :---- |

The leaderboard is included as a motivational feature for the JRun FYP prototype. Since the system does not use a trusted server-side validation mechanism, the leaderboard should not be claimed as fully protected against manipulated client-side running data.

### 

6. ### **Offline Activity Persistence and Synchronisation** {#offline-activity-persistence-and-synchronisation}

A runner may complete a running activity when there is no internet connection. In this situation, JRun retains the completed activity using Firestore’s local persistence mechanism and marks the activity as pending synchronisation. The runner can still view the locally stored activity in the running history.

When an internet connection becomes available, Firestore automatically synchronises the pending activity data to the cloud database. After the synchronisation is successful, the activity can be accessed from the runner’s authenticated devices and may be included in the shared weekly leaderboard. A pending activity must not affect the shared leaderboard until it has been successfully synchronised to Cloud Firestore.

**Algorithm 5: Offline Activity Synchronisation**

| START Runner ends a valid running activity IF internet connection is available THEN     Save activity and route points to Cloud Firestore     Mark activity as synchronised ELSE     Save activity through local Firestore persistence     Mark activity as pending synchronisation END IF WHEN internet connection becomes available     Synchronise pending activity to Cloud Firestore     IF synchronisation succeeds THEN         Mark activity as synchronised         Include activity in shared leaderboard calculation     ELSE         Retain pending status and retry when connectivity is available     END IF END |
| :---- |

The processing logic described in this section supports the functional requirements of JRun while maintaining the agreed project scope. The system uses local machine-learning prediction, Firebase-based data storage, Android GPS tracking, state-based event discovery, and weekly distance leaderboard ranking. JRun does not use Google Places API, REST APIs, Firebase Cloud Functions, event registration processing, weekly challenges, or real-time heart-rate monitoring.

9. ## **Chapter Summary** {#chapter-summary-2}

This chapter presented the system design for JRun. The chapter began with the overall use case diagram and detailed use case descriptions to explain the main functions available to runners. Activity diagrams were then used to show the sequence of actions and alternative flows for each main use case.

The chapter also presented the ERD and class diagram to define the data structure and software components of the application. User interface mock-ups were included to illustrate the proposed screens for user management, running tracking, performance prediction, event discovery, progress visualisation, and leaderboard viewing. In addition, the system architecture design explained the use of MVVM, Firebase services, Android Fused Location Provider, local Linear Regression prediction, and the external event website.

Finally, the key algorithms and processing logic described how JRun calculates running distance and pace, aggregates progress data, generates performance predictions, retrieves events, calculates weekly rankings, and synchronises offline activities. The designs presented in this chapter provide the foundation for the implementation and testing of JRun in the next chapter.

# **References**

1) Sun, R.-T., Han, W., Chang, H.-L., & Shaw, M. (2021). *Motivating adherence to exercise plans through a personalized mobile health app: Enhanced action design research approach*. *JMIR mHealth and uHealth, 9*(6), e19941. [https\://doi.org/10.2196/19941](https://doi.org/10.2196/19941)   
2) Information & Management. (2023). *Impacts of fitness app features on user well-being*. [Examining the impacts of fitness app features on user well-being \- ScienceDirect](https://www.sciencedirect.com/science/article/abs/pii/S0378720623000447)   
3) World Health Organization. (2021). *Global strategy on digital health 2020–2025*. World Health Organization. [https\://www\.who.int/publications/i/item/9789240020924](https://www.who.int/publications/i/item/9789240020924)   
4) Yang, Y., & Koenigstorfer, J. (2021). Determinants of fitness app usage and moderating impacts of education, motivation, and health behaviour. *Journal of Medical Internet Research, 23*(4). [https\://doi.org/10.2196/20540](https://doi.org/10.2196/20540)   
5) Alnasser, A., et al. (2022). The effectiveness of gamification in mobile health applications: A systematic review. *Healthcare, 10*(2), 367\. [https\://doi.org/10.3390/healthcare10020367](https://doi.org/10.3390/healthcare10020367)   
6) Davenport, T. H., & Bean, R. (2023). *The state of AI and analytics adoption*. MIT Sloan Management Review. [https\://sloanreview.mit.edu/](https://sloanreview.mit.edu/)   
7) Claudino, J. G., De Oliveira Capanema, D., De Souza, T. V., Serrão, J. C., Pereira, A. C. M., & Nassis, G. P. (2019). Current Approaches to the Use of Artificial Intelligence for Injury Risk Assessment and Performance Prediction in Team Sports: a Systematic Review. *Sports Medicine \- Open*, *5*(1), 28\. [https\://doi.org/10.1186/s40798-019-0202-3](https://doi.org/10.1186/s40798-019-0202-3)   
8) Adidas. (2025). *Adidas Running*. [https\://www\.adidas.com/](https://www.adidas.com/)  
9) Garmin. (2025). *Garmin Connect*. [https\://connect.garmin.com/](https://connect.garmin.com/)  
10) Nike. (2025). *Nike Run Club*. [https\://www\.nike.com/nrc-app](https://www.nike.com/nrc-app)  
11) Strava. (2025). *Strava*. [https\://www\.strava.com/](https://www.strava.com/)  
12) Performance and stability Comparison of React and Flutter: Cross-platform Application Development. (2022, October 6). IEEE Conference Publication | IEEE Xplore. [https\://ieeexplore.ieee.org/abstract/document/9996039](https://ieeexplore.ieee.org/abstract/document/9996039)   
13) Google. (2025a). *Flutter documentation*. [https\://docs.flutter.dev](https://docs.flutter.dev)  
14) Google. (2025). *Dart documentation*. [https\://dart.dev](https://dart.dev)  
15) Google Firebase. (2025b). *Cloud Firestore documentation*. [https\://firebase.google.com/docs/firestore](https://firebase.google.com/docs/firestore)  
16) Google Firebase. (2025). *Firebase Authentication documentation*. [https\://firebase.google.com/docs/auth](https://firebase.google.com/docs/auth)  
17) Boudry, F., Durand, F., Meric, H., & Mouakher, A. (2024). The role of machine learning methods in physiological explorations of endurance trained athletes: a mini-review. *Frontiers in Sports and Active Living*, *6*, 1440652\. [https\://doi.org/10.3389/fspor.2024.1440652](https://doi.org/10.3389/fspor.2024.1440652)   
18) Nie, Q., Morrow, D., Harris, M., & Rogers, W. (2021). Designing behavioral feedback visualizations to support health behavior change. *Innovation in Aging*, *5*(Supplement\_1), 123–124. [https\://doi.org/10.1093/geroni/igab046.477](https://doi.org/10.1093/geroni/igab046.477)   
19) Imbach, F., Sutton-Charani, N., Montmain, J., Candau, R., & Perrey, S. (2022). *The Use of Fitness-Fatigue Models for Sport Performance Modelling: Conceptual Issues and Contributions from Machine-Learning.* *Sports Medicine \- Open, 8*(29). [https\://doi.org/10.1186/s40798-022-00426-x](https://doi.org/10.1186/s40798-022-00426-x)    
20) Jordan, M. I., & Mitchell, T. M. (2021). *Machine learning: Trends, perspectives, and prospects.* Science, 349(6245), 255–260. [https\://doi.org/10.1126/science.aaa8415](https://doi.org/10.1126/science.aaa8415)   
21) James, G., Witten, D., Hastie, T., & Tibshirani, R. (2021). *An Introduction to Statistical Learning* (2nd ed.). Springer. [https\://www\.statlearning.com](https://www.statlearning.com)   
22) Musolf, A. M., Holzinger, E. R., Malley, J. D., & Bailey-Wilson, J. E. (2022). *What makes a good prediction? Feature importance and beginning to open the black box of machine learning in genetics*. Human Genetics, 141, 1515–1528. [https\://doi.org/10.1007/s00439-021-02402-z](https://doi.org/10.1007/s00439-021-02402-z)   
23) Sifaou, H., Kammoun, A., & Alouini, M.-S. (2021). *A Precise Performance Analysis of Support Vector Regression*. Proceedings of the 38th International Conference on Machine Learning (ICML 2021), PMLR 139, 9671–9680. [https\://proceedings.mlr.press/v139/sifaou21a.html](https://proceedings.mlr.press/v139/sifaou21a.html)  
24) Alzubaidi, L., Zhang, J., Humaidi, A. J., Al-Dujaili, A., Duan, Y., Al-Shamma, O., Santamaría, J., Fadhel, M. A., Al-Amidie, M., & Farhan, L. (2021). *Review of deep learning: Concepts, CNN architectures, challenges, applications, future directions*. Journal of Big Data, 8, 53\. [https\://doi.org/10.1186/s40537-021-00444-8](https://doi.org/10.1186/s40537-021-00444-8)   
25) Dong, H., Dacre, N., Baxter, D., & Ceylan, S. (2024). What is Agile Project Management? Developing a New Definition Following a Systematic Literature Review. *Project Management Journal*, *55*(6), 668–688. [https\://doi.org/10.1177/87569728241254095](https://doi.org/10.1177/87569728241254095)   
26) Sassa, A. C., De Almeida, I. A., Pereira, T. N. F., & De Oliveira, M. S. (2023). Scrum: A Systematic Literature Review. *International Journal of Advanced Computer Science and Applications*, *14*(4). [https\://doi.org/10.14569/ijacsa.2023.0140420](https://doi.org/10.14569/ijacsa.2023.0140420)   
27)   
  

This page is intentionally left blank to indicate the back cover. Ensure that the back cover is black in color.

