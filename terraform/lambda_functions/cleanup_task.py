"""
Cleanup Task Lambda Function
Purpose: Delete old files and archive data for cost optimization
Triggers: CloudWatch Event (Scheduled - Daily at 2 AM UTC)
Requirements Reference: Section 2.6 - "Implement Lambda for cleanup tasks"
"""

import json
import boto3
import os
from datetime import datetime, timedelta

# Initialize AWS clients
s3_client = boto3.client('s3')

# Environment variables
ENVIRONMENT = os.environ.get('ENVIRONMENT', 'dev')
RETENTION_DAYS = int(os.environ.get('RETENTION_DAYS', '30'))

# Service buckets to clean
SERVICE_BUCKETS = [
    os.environ.get('TTS_BUCKET', f'tts-service-storage-{ENVIRONMENT}'),
    os.environ.get('STT_BUCKET', f'stt-service-storage-{ENVIRONMENT}'),
    os.environ.get('CHAT_BUCKET', f'chat-service-storage-{ENVIRONMENT}'),
    os.environ.get('DOCUMENT_BUCKET', f'document-reader-storage-{ENVIRONMENT}'),
    os.environ.get('QUIZ_BUCKET', f'quiz-service-storage-{ENVIRONMENT}'),
]


def handler(event, context):
    """
    Main Lambda handler - runs on schedule to clean up old files
    
    Workflow:
    1. Iterate through all service S3 buckets
    2. Find objects older than retention period
    3. Delete old objects (or move to archive)
    4. Log cleanup statistics
    
    Args:
        event: CloudWatch scheduled event
        context: Lambda context object
    
    Returns:
        dict: Cleanup results with statistics
    """
    print(f"Cleanup Task Lambda started at {datetime.utcnow().isoformat()}")
    print(f"Environment: {ENVIRONMENT}")
    print(f"Retention period: {RETENTION_DAYS} days")
    
    cleanup_stats = {
        'total_files_deleted': 0,
        'total_bytes_freed': 0,
        'buckets_processed': [],
        'errors': []
    }
    
    cutoff_date = datetime.utcnow() - timedelta(days=RETENTION_DAYS)
    print(f"Deleting files older than: {cutoff_date.isoformat()}")
    
    for bucket_prefix in SERVICE_BUCKETS:
        bucket_stats = cleanup_bucket(bucket_prefix, cutoff_date)
        cleanup_stats['buckets_processed'].append(bucket_stats)
        cleanup_stats['total_files_deleted'] += bucket_stats.get('files_deleted', 0)
        cleanup_stats['total_bytes_freed'] += bucket_stats.get('bytes_freed', 0)
        if bucket_stats.get('error'):
            cleanup_stats['errors'].append(bucket_stats['error'])
    
    # Log summary
    print(f"Cleanup completed:")
    print(f"  Total files deleted: {cleanup_stats['total_files_deleted']}")
    print(f"  Total bytes freed: {cleanup_stats['total_bytes_freed']}")
    print(f"  Errors: {len(cleanup_stats['errors'])}")
    
    return {
        'statusCode': 200,
        'body': json.dumps({
            'message': 'Cleanup task completed',
            'stats': cleanup_stats,
            'timestamp': datetime.utcnow().isoformat()
        })
    }


def cleanup_bucket(bucket_prefix, cutoff_date):
    """
    Clean up old files from a single S3 bucket
    
    Args:
        bucket_prefix: Bucket name prefix to search for
        cutoff_date: Delete files older than this date
    
    Returns:
        dict: Cleanup statistics for this bucket
    """
    stats = {
        'bucket_prefix': bucket_prefix,
        'files_deleted': 0,
        'bytes_freed': 0,
        'error': None
    }
    
    try:
        # List all buckets and find matching ones
        buckets_response = s3_client.list_buckets()
        matching_buckets = [
            b['Name'] for b in buckets_response['Buckets']
            if b['Name'].startswith(bucket_prefix)
        ]
        
        if not matching_buckets:
            print(f"No buckets found matching prefix: {bucket_prefix}")
            return stats
        
        for bucket_name in matching_buckets:
            print(f"Processing bucket: {bucket_name}")
            
            # Use paginator for large buckets
            paginator = s3_client.get_paginator('list_objects_v2')
            
            objects_to_delete = []
            
            for page in paginator.paginate(Bucket=bucket_name):
                for obj in page.get('Contents', []):
                    last_modified = obj['LastModified'].replace(tzinfo=None)
                    
                    if last_modified < cutoff_date:
                        objects_to_delete.append({
                            'Key': obj['Key']
                        })
                        stats['bytes_freed'] += obj['Size']
                        
                        # Delete in batches of 1000 (S3 limit)
                        if len(objects_to_delete) >= 1000:
                            delete_objects(bucket_name, objects_to_delete)
                            stats['files_deleted'] += len(objects_to_delete)
                            objects_to_delete = []
            
            # Delete remaining objects
            if objects_to_delete:
                delete_objects(bucket_name, objects_to_delete)
                stats['files_deleted'] += len(objects_to_delete)
                
    except Exception as e:
        error_msg = f"Error cleaning bucket {bucket_prefix}: {str(e)}"
        print(error_msg)
        stats['error'] = error_msg
    
    return stats


def delete_objects(bucket_name, objects):
    """
    Delete multiple objects from S3 bucket
    
    Args:
        bucket_name: Name of the S3 bucket
        objects: List of objects to delete (with 'Key' field)
    """
    try:
        response = s3_client.delete_objects(
            Bucket=bucket_name,
            Delete={'Objects': objects}
        )
        
        deleted = response.get('Deleted', [])
        errors = response.get('Errors', [])
        
        print(f"Deleted {len(deleted)} objects from {bucket_name}")
        if errors:
            print(f"Errors deleting objects: {errors}")
            
    except Exception as e:
        print(f"Error deleting objects from {bucket_name}: {str(e)}")
        raise


# For local testing
if __name__ == "__main__":
    test_event = {"source": "aws.events"}
    result = handler(test_event, None)
    print(json.dumps(result, indent=2))
