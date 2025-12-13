"""
Base service utilities for Cloud Learning Platform microservices
Includes database, S3, and Kafka integrations
"""

import os
import json
import logging
from typing import Dict, Any, Optional
from datetime import datetime
from contextlib import contextmanager

import psycopg2
from psycopg2.extras import RealDictCursor
import boto3
from kafka import KafkaProducer, KafkaConsumer
from pythonjsonlogger import jsonlogger

# Setup JSON logging
logger = logging.getLogger(__name__)
logHandler = logging.StreamHandler()
formatter = jsonlogger.JsonFormatter()
logHandler.setFormatter(formatter)
logger.addHandler(logHandler)
logger.setLevel(logging.INFO)


class DatabaseConnection:
    """PostgreSQL database connection manager"""
    
    def __init__(self, host: str, port: int, database: str, user: str, password: str):
        self.host = host
        self.port = port
        self.database = database
        self.user = user
        self.password = password
        self.conn = None
    
    def connect(self):
        """Establish database connection"""
        try:
            self.conn = psycopg2.connect(
                host=self.host,
                port=self.port,
                database=self.database,
                user=self.user,
                password=self.password,
                connect_timeout=5
            )
            logger.info(f"Connected to database: {self.database}")
            return self.conn
        except Exception as e:
            logger.error(f"Database connection error: {str(e)}")
            raise
    
    def disconnect(self):
        """Close database connection"""
        if self.conn:
            self.conn.close()
            logger.info("Database connection closed")
    
    @contextmanager
    def get_cursor(self):
        """Context manager for database cursor"""
        cursor = self.conn.cursor(cursor_factory=RealDictCursor)
        try:
            yield cursor
            self.conn.commit()
        except Exception as e:
            self.conn.rollback()
            logger.error(f"Database operation error: {str(e)}")
            raise
        finally:
            cursor.close()
    
    def execute_query(self, query: str, params: tuple = None) -> list:
        """Execute SELECT query and return results"""
        with self.get_cursor() as cursor:
            cursor.execute(query, params or ())
            return cursor.fetchall()
    
    def execute_update(self, query: str, params: tuple = None) -> int:
        """Execute INSERT/UPDATE/DELETE and return affected rows"""
        with self.get_cursor() as cursor:
            cursor.execute(query, params or ())
            return cursor.rowcount


class S3Manager:
    """AWS S3 storage manager"""
    
    def __init__(self, bucket_name: str, region: str = "us-east-1"):
        self.bucket_name = bucket_name
        self.s3_client = boto3.client("s3", region_name=region)
        logger.info(f"S3Manager initialized for bucket: {bucket_name}")
    
    def upload_file(self, file_path: str, s3_key: str) -> bool:
        """Upload file to S3"""
        try:
            self.s3_client.upload_file(file_path, self.bucket_name, s3_key)
            logger.info(f"Uploaded {file_path} to s3://{self.bucket_name}/{s3_key}")
            return True
        except Exception as e:
            logger.error(f"S3 upload error: {str(e)}")
            return False
    
    def download_file(self, s3_key: str, file_path: str) -> bool:
        """Download file from S3"""
        try:
            self.s3_client.download_file(self.bucket_name, s3_key, file_path)
            logger.info(f"Downloaded s3://{self.bucket_name}/{s3_key} to {file_path}")
            return True
        except Exception as e:
            logger.error(f"S3 download error: {str(e)}")
            return False
    
    def list_objects(self, prefix: str = "") -> list:
        """List objects in bucket with optional prefix"""
        try:
            response = self.s3_client.list_objects_v2(
                Bucket=self.bucket_name,
                Prefix=prefix
            )
            return response.get("Contents", [])
        except Exception as e:
            logger.error(f"S3 list error: {str(e)}")
            return []
    
    def delete_file(self, s3_key: str) -> bool:
        """Delete file from S3"""
        try:
            self.s3_client.delete_object(Bucket=self.bucket_name, Key=s3_key)
            logger.info(f"Deleted s3://{self.bucket_name}/{s3_key}")
            return True
        except Exception as e:
            logger.error(f"S3 delete error: {str(e)}")
            return False


class KafkaManager:
    """Kafka message broker manager for event streaming"""
    
    def __init__(self, bootstrap_servers: str):
        self.bootstrap_servers = bootstrap_servers.split(",")
        self.producer = None
        self.consumer = None
    
    def get_producer(self) -> KafkaProducer:
        """Get or create Kafka producer"""
        if not self.producer:
            try:
                self.producer = KafkaProducer(
                    bootstrap_servers=self.bootstrap_servers,
                    value_serializer=lambda v: json.dumps(v).encode("utf-8"),
                    acks="all",
                    retries=3
                )
                logger.info(f"Kafka producer initialized: {self.bootstrap_servers}")
            except Exception as e:
                logger.error(f"Kafka producer error: {str(e)}")
                raise
        return self.producer
    
    def publish_event(self, topic: str, event: Dict[str, Any]) -> bool:
        """Publish event to Kafka topic"""
        try:
            producer = self.get_producer()
            future = producer.send(topic, value=event)
            future.get(timeout=10)
            logger.info(f"Published event to topic '{topic}': {event}")
            return True
        except Exception as e:
            logger.error(f"Kafka publish error: {str(e)}")
            return False
    
    def get_consumer(self, topic: str, group_id: str):
        """Create Kafka consumer for topic"""
        try:
            consumer = KafkaConsumer(
                topic,
                bootstrap_servers=self.bootstrap_servers,
                group_id=group_id,
                value_deserializer=lambda m: json.loads(m.decode("utf-8")),
                auto_offset_reset="earliest",
                enable_auto_commit=True
            )
            logger.info(f"Kafka consumer created for topic: {topic}")
            return consumer
        except Exception as e:
            logger.error(f"Kafka consumer error: {str(e)}")
            raise
    
    def close(self):
        """Close Kafka connections"""
        if self.producer:
            self.producer.close()
            logger.info("Kafka producer closed")
        if self.consumer:
            self.consumer.close()
            logger.info("Kafka consumer closed")


class ServiceConfig:
    """Configuration loader for microservices"""
    
    @staticmethod
    def get_db_config(service_name: str) -> Dict[str, str]:
        """Get database configuration for service"""
        db_configs = {
            "user_and_chat": {
                "host": os.getenv("USER_CHAT_DB_HOST"),
                "port": int(os.getenv("USER_CHAT_DB_PORT", 5432)),
                "database": os.getenv("USER_CHAT_DB_NAME", "usermanagement"),
                "user": os.getenv("USER_CHAT_DB_USER"),
                "password": os.getenv("USER_CHAT_DB_PASSWORD"),
            },
            "documents_and_quiz": {
                "host": os.getenv("DOCS_QUIZ_DB_HOST"),
                "port": int(os.getenv("DOCS_QUIZ_DB_PORT", 5432)),
                "database": os.getenv("DOCS_QUIZ_DB_NAME", "documentreader"),
                "user": os.getenv("DOCS_QUIZ_DB_USER"),
                "password": os.getenv("DOCS_QUIZ_DB_PASSWORD"),
            }
        }
        return db_configs.get(service_name, {})
    
    @staticmethod
    def get_s3_bucket(service_name: str) -> str:
        """Get S3 bucket name for service"""
        buckets = {
            "tts": os.getenv("TTS_BUCKET", "tts-service-storage-dev"),
            "stt": os.getenv("STT_BUCKET", "stt-service-storage-dev"),
            "chat": os.getenv("CHAT_BUCKET", "chat-service-storage-dev"),
            "document_reader": os.getenv("DOC_READER_BUCKET", "document-reader-storage-dev"),
            "quiz": os.getenv("QUIZ_BUCKET", "quiz-service-storage-dev"),
        }
        bucket_name = buckets.get(service_name, "")
        if not bucket_name:
            logger.warning(f"Bucket not configured for service: {service_name}")
        return bucket_name
    
    @staticmethod
    def get_kafka_servers() -> str:
        """Get Kafka bootstrap servers"""
        return os.getenv(
            "KAFKA_BOOTSTRAP_SERVERS",
            "10.0.30.32:9092,10.0.31.146:9092,10.0.30.245:9092"
        )


def get_timestamp() -> str:
    """Get current timestamp in ISO format"""
    return datetime.utcnow().isoformat() + "Z"


def log_request(method: str, path: str, status: int, duration_ms: float):
    """Log HTTP request with metrics"""
    logger.info(f"HTTP {method} {path} - Status: {status} - Duration: {duration_ms}ms")
