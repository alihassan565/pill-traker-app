-- Database: chaudhar_Ali

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+05:00"; -- Adjust as per server time

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `chaudhar_Ali`
--

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `uid` varchar(128) NOT NULL,
  `email` varchar(255) NOT NULL,
  `first_name` varchar(100) DEFAULT NULL,
  `last_name` varchar(100) DEFAULT NULL,
  `phone` varchar(50) DEFAULT NULL,
  `date_of_birth` datetime DEFAULT NULL,
  `medical_conditions` text DEFAULT NULL,
  `alarm_tone_uri` varchar(255) DEFAULT NULL,
  `is_voice_enabled` tinyint(1) DEFAULT 0,
  `created_at` timestamp DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`uid`),
  UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `medicines`
--

CREATE TABLE `medicines` (
  `id` varchar(64) NOT NULL,
  `user_id` varchar(128) NOT NULL,
  `name` varchar(255) NOT NULL,
  `dosage` varchar(100) NOT NULL,
  `times` json NOT NULL COMMENT 'JSON array of time strings/timestamps',
  `days_of_week` json NOT NULL COMMENT 'JSON array of integers 1-7',
  `is_serious` tinyint(1) DEFAULT 0,
  `instructions` text DEFAULT NULL,
  `pre_reminder_minutes` int(11) DEFAULT NULL,
  `created_at` datetime DEFAULT NULL,
  `updated_at` datetime DEFAULT NULL,
  `version` int(11) DEFAULT 1,
  `current_inventory` int(11) DEFAULT 0,
  `refill_threshold` int(11) DEFAULT 5,
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `medicines_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`uid`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `medicine_records`
--

CREATE TABLE `medicine_records` (
  `id` varchar(64) NOT NULL,
  `user_id` varchar(128) NOT NULL,
  `medicine_id` varchar(64) NOT NULL,
  `scheduled_time` datetime NOT NULL,
  `taken_at` datetime DEFAULT NULL,
  `is_taken` tinyint(1) DEFAULT 0,
  `is_missed` tinyint(1) DEFAULT 0,
  `updated_manually` tinyint(1) DEFAULT 0,
  `updated_manually_at` datetime DEFAULT NULL,
  `medicine_name` varchar(255) DEFAULT NULL,
  `medicine_dosage` varchar(100) DEFAULT NULL,
  `medicine_version` int(11) DEFAULT NULL,
  `last_notification_sent_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  KEY `medicine_id` (`medicine_id`),
  CONSTRAINT `medicine_records_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`uid`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `medicine_records_ibfk_2` FOREIGN KEY (`medicine_id`) REFERENCES `medicines` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
