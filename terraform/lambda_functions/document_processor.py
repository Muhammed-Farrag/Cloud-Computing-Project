"""
Document Processor Lambda Function
Purpose: Processes documents when uploaded to S3
Triggers: S3 Event (document-reader-storage bucket)
Requirements Reference: Section 2.6 - "Create Lambda function for S3 event processing"
"""

import json
import boto3
import os
import urllib.parse
from datetime import datetime

# Initialize AWS clients
s3_client = boto3.client('s3')

# Environment variables
ENVIRONMENT = os.environ.get('ENVIRONMENT', 'dev')
PROJECT_NAME = os.environ.get('PROJECT_NAME', 'cloud-learning')
DOCUMENT_BUCKET = os.environ.get('DOCUMENT_BUCKET', 'document-reader-storage')


def handler(event, context):
    """
    Main Lambda handler - triggered when document is uploaded to S3
    
    Workflow:
    1. Receive S3 event notification
    2. Extract document metadata
    3. Log processing start
    4. (In production: trigger document extraction, send to Kafka)
    5. Return success response
    
    Args:
        event: S3 event containing bucket and key information
        context: Lambda context object
    
    Returns:
        dict: Processing result with status code and message
    """
    print(f"Document Processor Lambda started at {datetime.utcnow().isoformat()}")
    print(f"Environment: {ENVIRONMENT}")
    print(f"Event received: {json.dumps(event)}")
    
    processed_documents = []
    
    try:
        # Process each record in the S3 event
        for record in event.get('Records', []):
            # Skip if not an S3 event
            if record.get('eventSource') != 'aws:s3':
                continue
                
            # Extract S3 bucket and key
            bucket = record['s3']['bucket']['name']
            key = urllib.parse.unquote_plus(record['s3']['object']['key'])
            size = record['s3']['object'].get('size', 0)
            
            print(f"Processing document: s3://{bucket}/{key}")
            print(f"Document size: {size} bytes")
            
            # Get document metadata
            try:
                response = s3_client.head_object(Bucket=bucket, Key=key)
                content_type = response.get('ContentType', 'unknown')
                last_modified = response.get('LastModified', datetime.utcnow()).isoformat()
                
                document_info = {
                    'bucket': bucket,
                    'key': key,
                    'size': size,
                    'content_type': content_type,
                    'last_modified': last_modified,
                    'status': 'processed'
                }
                
                # Determine document type
                file_extension = key.split('.')[-1].lower() if '.' in key else 'unknown'
                document_info['file_type'] = file_extension
                
                # Validate supported formats (PDF, DOCX, TXT per requirements)
                supported_formats = ['pdf', 'docx', 'txt', 'doc']
                if file_extension in supported_formats:
                    document_info['processing_status'] = 'queued'
                    print(f"Document queued for processing: {key}")
                    
                    # TODO: In production, send message to Kafka topic 'document.uploaded'
                    # kafka_producer.send('document.uploaded', document_info)
                    
                else:
                    document_info['processing_status'] = 'unsupported_format'
                    print(f"Unsupported document format: {file_extension}")
                
                processed_documents.append(document_info)
                
            except Exception as e:
                print(f"Error getting document metadata: {str(e)}")
                processed_documents.append({
                    'bucket': bucket,
                    'key': key,
                    'status': 'error',
                    'error': str(e)
                })
        
        return {
            'statusCode': 200,
            'body': json.dumps({
                'message': 'Documents processed successfully',
                'documents_processed': len(processed_documents),
                'documents': processed_documents,
                'timestamp': datetime.utcnow().isoformat()
            })
        }
        
    except Exception as e:
        print(f"Error processing documents: {str(e)}")
        return {
            'statusCode': 500,
            'body': json.dumps({
                'message': 'Error processing documents',
                'error': str(e),
                'timestamp': datetime.utcnow().isoformat()
            })
        }


# For local testing
if __name__ == "__main__":
    # Sample S3 event for testing
    test_event = {
        "Records": [
            {
                "eventSource": "aws:s3",
                "s3": {
                    "bucket": {"name": "document-reader-storage-dev"},
                    "object": {"key": "test-document.pdf", "size": 1024}
                }
            }
        ]
    }
    result = handler(test_event, None)
    print(json.dumps(result, indent=2))
