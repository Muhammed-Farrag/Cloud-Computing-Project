"""
Kafka Consumer Monitor Lambda Function
Purpose: Monitor Kafka consumer lag and health, send alerts if needed
Triggers: CloudWatch Event (Scheduled - Every 5 minutes)
Requirements Reference: Section 2.6 - "Create Lambda for Kafka consumer monitoring"

Note: This Lambda runs in VPC to access Kafka brokers in private subnets
"""

import json
import os
import socket
from datetime import datetime

# Environment variables
ENVIRONMENT = os.environ.get('ENVIRONMENT', 'dev')
KAFKA_BROKERS = os.environ.get('KAFKA_BROKERS', 'kafka-broker-1:9092,kafka-broker-2:9092,kafka-broker-3:9092')
ALERT_THRESHOLD = int(os.environ.get('ALERT_THRESHOLD', '1000'))

# Parse Kafka broker list
BROKER_LIST = [broker.strip() for broker in KAFKA_BROKERS.split(',')]

# Kafka topics to monitor (from project requirements)
KAFKA_TOPICS = [
    'document.uploaded',
    'document.processed',
    'notes.generated',
    'quiz.requested',
    'quiz.generated',
    'audio.transcription.requested',
    'audio.transcription.completed',
    'audio.generation.requested',
    'audio.generation.completed',
    'chat.message'
]


def handler(event, context):
    """
    Main Lambda handler - monitors Kafka consumer health
    
    Workflow:
    1. Check Kafka broker connectivity
    2. Get consumer group lag for each topic
    3. Alert if lag exceeds threshold
    4. Log monitoring results
    
    Args:
        event: CloudWatch scheduled event
        context: Lambda context object
    
    Returns:
        dict: Monitoring results
    """
    print(f"Kafka Monitor Lambda started at {datetime.utcnow().isoformat()}")
    print(f"Environment: {ENVIRONMENT}")
    print(f"Brokers: {KAFKA_BROKERS}")
    print(f"Alert threshold: {ALERT_THRESHOLD} messages")
    
    monitoring_results = {
        'broker_status': [],
        'topic_status': [],
        'alerts': [],
        'overall_health': 'healthy'
    }
    
    # Step 1: Check broker connectivity
    for broker in BROKER_LIST:
        broker_status = check_broker_connectivity(broker)
        monitoring_results['broker_status'].append(broker_status)
        
        if broker_status['status'] != 'healthy':
            monitoring_results['overall_health'] = 'degraded'
            monitoring_results['alerts'].append({
                'type': 'broker_unhealthy',
                'broker': broker,
                'message': broker_status.get('error', 'Unknown error')
            })
    
    # Step 2: Check topics (simulated - in production use kafka-python library)
    for topic in KAFKA_TOPICS:
        topic_status = check_topic_status(topic)
        monitoring_results['topic_status'].append(topic_status)
        
        # Check for lag alerts
        if topic_status.get('consumer_lag', 0) > ALERT_THRESHOLD:
            monitoring_results['alerts'].append({
                'type': 'high_consumer_lag',
                'topic': topic,
                'lag': topic_status['consumer_lag'],
                'threshold': ALERT_THRESHOLD
            })
            monitoring_results['overall_health'] = 'warning'
    
    # Log alerts if any
    if monitoring_results['alerts']:
        print(f"ALERTS DETECTED: {len(monitoring_results['alerts'])}")
        for alert in monitoring_results['alerts']:
            print(f"  - {alert['type']}: {json.dumps(alert)}")
        
        # TODO: In production, send alerts via SNS
        # send_sns_alert(monitoring_results['alerts'])
    else:
        print("No alerts - all systems healthy")
    
    # Summary
    healthy_brokers = sum(1 for b in monitoring_results['broker_status'] if b['status'] == 'healthy')
    total_brokers = len(monitoring_results['broker_status'])
    print(f"Broker health: {healthy_brokers}/{total_brokers} healthy")
    
    return {
        'statusCode': 200,
        'body': json.dumps({
            'message': 'Kafka monitoring completed',
            'results': monitoring_results,
            'timestamp': datetime.utcnow().isoformat()
        })
    }


def check_broker_connectivity(broker_address):
    """
    Check if a Kafka broker is reachable
    
    Args:
        broker_address: Kafka broker address (host:port)
    
    Returns:
        dict: Broker status
    """
    status = {
        'broker': broker_address,
        'status': 'unknown',
        'response_time_ms': None,
        'error': None
    }
    
    try:
        # Parse host and port
        if ':' in broker_address:
            host, port = broker_address.split(':')
            port = int(port)
        else:
            host = broker_address
            port = 9092
        
        # Attempt TCP connection
        start_time = datetime.utcnow()
        sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        sock.settimeout(5)  # 5 second timeout
        
        result = sock.connect_ex((host, port))
        
        end_time = datetime.utcnow()
        response_time = (end_time - start_time).total_seconds() * 1000
        
        sock.close()
        
        if result == 0:
            status['status'] = 'healthy'
            status['response_time_ms'] = round(response_time, 2)
        else:
            status['status'] = 'unreachable'
            status['error'] = f'Connection failed with code {result}'
            
    except socket.timeout:
        status['status'] = 'timeout'
        status['error'] = 'Connection timed out after 5 seconds'
    except socket.gaierror as e:
        status['status'] = 'dns_error'
        status['error'] = f'DNS resolution failed: {str(e)}'
    except Exception as e:
        status['status'] = 'error'
        status['error'] = str(e)
    
    print(f"Broker {broker_address}: {status['status']}")
    return status


def check_topic_status(topic_name):
    """
    Check status and consumer lag for a Kafka topic
    
    Note: This is a simplified implementation. In production, use kafka-python
    library to get actual consumer group lag.
    
    Args:
        topic_name: Name of the Kafka topic
    
    Returns:
        dict: Topic status including simulated lag
    """
    # In production, you would use kafka-python:
    # from kafka import KafkaAdminClient, KafkaConsumer
    # admin = KafkaAdminClient(bootstrap_servers=BROKER_LIST)
    # consumer = KafkaConsumer(topic_name, bootstrap_servers=BROKER_LIST)
    
    # Simulated response for demonstration
    import random
    
    status = {
        'topic': topic_name,
        'status': 'active',
        'partition_count': 3,  # Simulated
        'consumer_lag': random.randint(0, 500),  # Simulated lag
        'messages_per_minute': random.randint(10, 100)  # Simulated throughput
    }
    
    return status


def send_sns_alert(alerts):
    """
    Send alerts via SNS (placeholder for production)
    
    Args:
        alerts: List of alert objects
    """
    # In production:
    # import boto3
    # sns = boto3.client('sns')
    # sns.publish(
    #     TopicArn='arn:aws:sns:region:account:kafka-alerts',
    #     Message=json.dumps(alerts),
    #     Subject='Kafka Monitoring Alert'
    # )
    print(f"Would send {len(alerts)} alerts via SNS")


# For local testing
if __name__ == "__main__":
    test_event = {"source": "aws.events"}
    result = handler(test_event, None)
    print(json.dumps(result, indent=2))
