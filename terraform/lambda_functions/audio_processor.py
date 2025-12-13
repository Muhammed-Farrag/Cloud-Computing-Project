"""
Audio Processor Lambda Function
Purpose: Handle TTS and STT audio file processing completion
Triggers: S3 Event (tts-service-storage and stt-service-storage buckets)
Requirements Reference: Section 2.6 - S3 event processing for audio services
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
TTS_BUCKET = os.environ.get('TTS_BUCKET', f'tts-service-storage-{ENVIRONMENT}')
STT_BUCKET = os.environ.get('STT_BUCKET', f'stt-service-storage-{ENVIRONMENT}')

# Supported audio formats
AUDIO_FORMATS = ['mp3', 'wav', 'ogg', 'flac', 'm4a', 'webm']


def handler(event, context):
    """
    Main Lambda handler - triggered when audio file is uploaded/processed
    
    Workflow:
    1. Receive S3 event notification
    2. Determine if TTS or STT based on bucket
    3. Extract audio metadata
    4. Send completion event to Kafka
    5. Return success response
    
    Args:
        event: S3 event containing bucket and key information
        context: Lambda context object
    
    Returns:
        dict: Processing result with status code and message
    """
    print(f"Audio Processor Lambda started at {datetime.utcnow().isoformat()}")
    print(f"Environment: {ENVIRONMENT}")
    print(f"Event received: {json.dumps(event)}")
    
    processed_audio = []
    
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
            event_type = record.get('eventName', 'Unknown')
            
            print(f"Processing audio: s3://{bucket}/{key}")
            print(f"Event type: {event_type}")
            print(f"File size: {size} bytes")
            
            # Determine service type based on bucket
            service_type = determine_service_type(bucket)
            print(f"Service type: {service_type}")
            
            # Get audio metadata
            audio_info = process_audio_file(bucket, key, size, service_type)
            processed_audio.append(audio_info)
            
            # Determine Kafka topic based on service type
            if service_type == 'tts':
                kafka_topic = 'audio.generation.completed'
            elif service_type == 'stt':
                kafka_topic = 'audio.transcription.completed'
            else:
                kafka_topic = 'audio.processed'
            
            # TODO: In production, send to Kafka
            # kafka_producer.send(kafka_topic, audio_info)
            print(f"Would send to Kafka topic: {kafka_topic}")
        
        return {
            'statusCode': 200,
            'body': json.dumps({
                'message': 'Audio files processed successfully',
                'files_processed': len(processed_audio),
                'audio_files': processed_audio,
                'timestamp': datetime.utcnow().isoformat()
            })
        }
        
    except Exception as e:
        print(f"Error processing audio: {str(e)}")
        return {
            'statusCode': 500,
            'body': json.dumps({
                'message': 'Error processing audio files',
                'error': str(e),
                'timestamp': datetime.utcnow().isoformat()
            })
        }


def determine_service_type(bucket_name):
    """
    Determine if this is a TTS or STT operation based on bucket name
    
    Args:
        bucket_name: Name of the S3 bucket
    
    Returns:
        str: 'tts', 'stt', or 'unknown'
    """
    if 'tts' in bucket_name.lower():
        return 'tts'
    elif 'stt' in bucket_name.lower():
        return 'stt'
    else:
        return 'unknown'


def process_audio_file(bucket, key, size, service_type):
    """
    Process an audio file and extract metadata
    
    Args:
        bucket: S3 bucket name
        key: S3 object key
        size: File size in bytes
        service_type: 'tts' or 'stt'
    
    Returns:
        dict: Audio file metadata and processing status
    """
    audio_info = {
        'bucket': bucket,
        'key': key,
        'size': size,
        'service_type': service_type,
        'status': 'processed',
        'processed_at': datetime.utcnow().isoformat()
    }
    
    try:
        # Get object metadata from S3
        response = s3_client.head_object(Bucket=bucket, Key=key)
        
        audio_info['content_type'] = response.get('ContentType', 'unknown')
        audio_info['last_modified'] = response.get('LastModified', datetime.utcnow()).isoformat()
        
        # Extract file extension
        file_extension = key.split('.')[-1].lower() if '.' in key else 'unknown'
        audio_info['format'] = file_extension
        
        # Validate audio format
        if file_extension in AUDIO_FORMATS:
            audio_info['format_valid'] = True
        else:
            audio_info['format_valid'] = False
            audio_info['warning'] = f'Unexpected audio format: {file_extension}'
        
        # Extract custom metadata if present
        metadata = response.get('Metadata', {})
        if metadata:
            audio_info['custom_metadata'] = metadata
            
            # Check for duration if provided
            if 'duration' in metadata:
                audio_info['duration_seconds'] = float(metadata['duration'])
            
            # Check for user ID if provided
            if 'user-id' in metadata:
                audio_info['user_id'] = metadata['user-id']
        
        # Service-specific processing
        if service_type == 'tts':
            audio_info = process_tts_output(audio_info)
        elif service_type == 'stt':
            audio_info = process_stt_input(audio_info)
        
        print(f"Processed audio: {json.dumps(audio_info)}")
        
    except Exception as e:
        audio_info['status'] = 'error'
        audio_info['error'] = str(e)
        print(f"Error processing audio file: {str(e)}")
    
    return audio_info


def process_tts_output(audio_info):
    """
    Additional processing for TTS output files
    
    Args:
        audio_info: Audio metadata dictionary
    
    Returns:
        dict: Updated audio metadata
    """
    audio_info['processing_type'] = 'text_to_speech'
    
    # TTS outputs are typically MP3 or WAV
    expected_formats = ['mp3', 'wav', 'ogg']
    if audio_info.get('format') in expected_formats:
        audio_info['ready_for_playback'] = True
    else:
        audio_info['ready_for_playback'] = False
    
    # Estimate duration based on file size (rough estimate for MP3)
    if 'duration_seconds' not in audio_info and audio_info.get('format') == 'mp3':
        # Approximate: 128 kbps MP3 = ~16 KB per second
        estimated_duration = audio_info.get('size', 0) / 16000
        audio_info['estimated_duration_seconds'] = round(estimated_duration, 2)
    
    return audio_info


def process_stt_input(audio_info):
    """
    Additional processing for STT input files
    
    Args:
        audio_info: Audio metadata dictionary
    
    Returns:
        dict: Updated audio metadata
    """
    audio_info['processing_type'] = 'speech_to_text'
    
    # STT can handle various formats
    supported_for_transcription = ['mp3', 'wav', 'flac', 'm4a', 'ogg', 'webm']
    if audio_info.get('format') in supported_for_transcription:
        audio_info['ready_for_transcription'] = True
    else:
        audio_info['ready_for_transcription'] = False
        audio_info['warning'] = 'Audio format may not be supported for transcription'
    
    # Check file size limits (AWS Transcribe has limits)
    max_size_mb = 2000  # 2GB limit
    size_mb = audio_info.get('size', 0) / (1024 * 1024)
    audio_info['size_mb'] = round(size_mb, 2)
    
    if size_mb > max_size_mb:
        audio_info['warning'] = f'File size ({size_mb:.2f} MB) exceeds recommended limit'
    
    return audio_info


# For local testing
if __name__ == "__main__":
    # Sample S3 event for testing
    test_event = {
        "Records": [
            {
                "eventSource": "aws:s3",
                "eventName": "ObjectCreated:Put",
                "s3": {
                    "bucket": {"name": "tts-service-storage-dev-abc123"},
                    "object": {"key": "output/speech_12345.mp3", "size": 524288}
                }
            }
        ]
    }
    result = handler(test_event, None)
    print(json.dumps(result, indent=2))
