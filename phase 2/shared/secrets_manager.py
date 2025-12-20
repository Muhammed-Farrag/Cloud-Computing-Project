"""
Secret Manager Utility Module
Purpose: Secure credential retrieval from AWS Secrets Manager
Used by all microservices to fetch database credentials at runtime
"""

import boto3
import json
import logging
from typing import Dict, Optional
from functools import lru_cache
import os

logger = logging.getLogger(__name__)


class SecretsManagerClient:
    """Wrapper for AWS Secrets Manager with caching and error handling"""

    def __init__(self, region: str = "us-east-1"):
        self.region = region
        self.client = boto3.client("secretsmanager", region_name=region)

    @lru_cache(maxsize=10)
    def get_secret(self, secret_name: str) -> Dict[str, str]:
        """
        Retrieve and cache a secret from Secrets Manager
        
        Args:
            secret_name: Name of the secret (e.g., "/dev/document-reader/db-credentials")
        
        Returns:
            Dictionary containing secret values
        
        Raises:
            Exception: If secret retrieval fails
        """
        try:
            logger.info(f"Fetching secret: {secret_name}")
            response = self.client.get_secret_value(SecretId=secret_name)

            # SecretString is returned for string-based secrets
            if "SecretString" in response:
                secret = json.loads(response["SecretString"])
                logger.debug(f"Successfully retrieved secret: {secret_name}")
                return secret
            else:
                logger.error(f"SecretBinary not supported for: {secret_name}")
                raise ValueError("SecretBinary format is not supported")

        except self.client.exceptions.ResourceNotFoundException:
            logger.error(f"Secret not found: {secret_name}")
            raise
        except self.client.exceptions.InvalidRequestException as e:
            logger.error(f"Invalid request for secret {secret_name}: {e}")
            raise
        except json.JSONDecodeError as e:
            logger.error(f"Failed to parse secret JSON for {secret_name}: {e}")
            raise
        except Exception as e:
            logger.error(f"Unexpected error retrieving secret {secret_name}: {e}")
            raise

    def get_database_url(self, service_name: str, environment: Optional[str] = None) -> str:
        """
        Construct database URL from secrets
        
        Args:
            service_name: Name of the microservice (document-reader, quiz, chat, stt, tts)
            environment: Environment name (defaults to ENVIRONMENT env var or 'dev')
        
        Returns:
            PostgreSQL connection URL
        """
        if environment is None:
            environment = os.getenv("ENVIRONMENT", "dev")

        secret_name = f"/{environment}/{service_name}/db-credentials"
        credentials = self.get_secret(secret_name)

        return credentials.get(
            "url",
            f"postgresql://{credentials['username']}:{credentials['password']}"
            f"@{credentials['host']}:{credentials['port']}/{credentials['dbname']}"
        )


# Global instance (lazy loaded)
_secrets_client: Optional[SecretsManagerClient] = None


def get_secrets_client() -> SecretsManagerClient:
    """Get or create the global Secrets Manager client"""
    global _secrets_client
    if _secrets_client is None:
        _secrets_client = SecretsManagerClient()
    return _secrets_client


def get_db_credentials(service_name: str, environment: Optional[str] = None) -> Dict[str, str]:
    """
    Convenience function to retrieve database credentials
    
    Args:
        service_name: Service name (document-reader, quiz, chat, stt, tts)
        environment: Environment (dev, staging, prod) - defaults to ENVIRONMENT env var
    
    Returns:
        Dictionary with keys: username, password, host, port, dbname, engine, url
    """
    if environment is None:
        environment = os.getenv("ENVIRONMENT", "dev")

    client = get_secrets_client()
    secret_name = f"/{environment}/{service_name}/db-credentials"
    return client.get_secret(secret_name)


def get_database_url(service_name: str, environment: Optional[str] = None) -> str:
    """
    Convenience function to get database connection URL
    
    Args:
        service_name: Service name (document-reader, quiz, chat, stt, tts)
        environment: Environment (dev, staging, prod) - defaults to ENVIRONMENT env var
    
    Returns:
        PostgreSQL connection URL string
    """
    client = get_secrets_client()
    return client.get_database_url(service_name, environment)


# Example usage for different services:
if __name__ == "__main__":
    # Document Reader Service
    doc_reader_creds = get_db_credentials("document-reader")
    print(f"Document Reader DB Host: {doc_reader_creds['host']}")

    # Chat Service
    chat_url = get_database_url("chat")
    print(f"Chat Service Database URL: {chat_url}")

    # Quiz Service
    quiz_creds = get_db_credentials("quiz")
    print(f"Quiz Service User: {quiz_creds['username']}")
